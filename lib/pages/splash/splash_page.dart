import 'dart:async';
import 'dart:ui';

import 'package:abpos/app_bindings.dart';
import 'package:abpos/routes/app_routes.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// The first screen, shown while the data loads. The two halves of the logo
/// part and snap together. A finger can pull them apart, and the app waits
/// until it lets go.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  static const _logo = AssetImage('assets/images/logo_mark.webp');

  /// The launch screen of Android shows the logo in this size too.
  static const _logoSize = 160.0;

  static const _openGap = 28.0;
  static const _maxGap = 64.0;
  static const _touchWidth = _logoSize + 2 * _maxGap;

  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 420,
    ratio: 0.4,
  );

  /// How far each half is from its place. Below 0 the halves have hit each
  /// other.
  late final _gap = AnimationController.unbounded(vsync: this)
    ..addListener(_onMove);

  Timer? _nameTimer;
  bool _isStarted = false;
  bool _isLoaded = false;
  bool _hasFailed = false;
  bool _showsName = false;
  bool _isIntroOver = false;
  bool _isTouched = false;
  bool _wasPulled = false;
  bool _pullsRight = false;
  bool _isLeaving = false;

  @override
  void initState() {
    super.initState();
    // Keeps the launch screen of Android until the logo can be drawn.
    WidgetsBinding.instance.deferFirstFrame();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_isStarted) return;
    _isStarted = true;

    final isStill = MediaQuery.disableAnimationsOf(context);
    precacheImage(_logo, context).whenComplete(() {
      WidgetsBinding.instance.allowFirstFrame();
      if (mounted) isStill ? _showName() : _part();
    });
  }

  @override
  void dispose() {
    _nameTimer?.cancel();
    _gap.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      await AppBindings.initServices();
      if (!mounted) return;
      setState(() => _isLoaded = true);
      _openHome();
    } catch (error, stack) {
      debugPrint('Starting the app failed: $error\n$stack');
      if (mounted) setState(() => _hasFailed = true);
    }
  }

  void _retry() {
    setState(() => _hasFailed = false);
    _load();
  }

  void _openHome() {
    final isBusy = _isTouched || _gap.isAnimating;
    if (!mounted || _isLeaving || !_isLoaded || !_isIntroOver || isBusy) return;
    _isLeaving = true;
    Get.offAllNamed(AppRoutes.home);
  }

  /// Opens the logo a little and lets it snap together.
  void _part() {
    _gap
        .animateTo(
          _openGap,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        )
        .then((_) => _snap());
  }

  void _snap() {
    _gap
        .animateWith(
          SpringSimulation(
            _spring,
            _gap.value,
            0,
            0,
            snapToEnd: true,
            tolerance: const Tolerance(distance: 0.3, velocity: 10),
          ),
        )
        .then((_) => _openHome());
  }

  void _onMove() {
    if (_gap.value >= 0) return;
    if (_wasPulled) {
      _wasPulled = false;
      HapticFeedback.lightImpact();
    }
    if (!_showsName) _showName();
  }

  void _showName() {
    setState(() => _showsName = true);
    _nameTimer = Timer(const Duration(milliseconds: 700), () {
      setState(() => _isIntroOver = true);
      _openHome();
    });
  }

  void _onTouch(DragDownDetails details) {
    _isTouched = true;
    _pullsRight = details.localPosition.dx > _touchWidth / 2;
    _gap.stop();
  }

  void _onPull(DragUpdateDetails details) {
    _wasPulled = true;
    final pull = _pullsRight ? details.delta.dx : -details.delta.dx;
    final gap = clampDouble(_gap.value, 0, _maxGap);
    // Gets harder the further the halves are apart.
    _gap.value = clampDouble(gap + pull * (1 - gap / _maxGap), 0, _maxGap);
  }

  void _onRelease() {
    _isTouched = false;
    // After a tap the halves are still together.
    _gap.value < 4 ? _part() : _snap();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: Center(
          // The logo is exactly in the middle, as on the launch screen.
          child: Column(
            children: [
              const Spacer(),
              _buildLogo(),
              Expanded(child: SingleChildScrollView(child: _buildBelow())),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onPanDown: _onTouch,
      onPanUpdate: _onPull,
      onPanEnd: (_) => _onRelease(),
      onPanCancel: _onRelease,
      child: SizedBox(
        width: _touchWidth,
        height: _logoSize,
        child: AnimatedBuilder(
          animation: _gap,
          builder: (context, _) {
            // The halves can't pass each other, so they bounce back.
            final gap = _gap.value.abs();
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildHalf(Alignment.centerLeft, -gap),
                _buildHalf(Alignment.centerRight, gap),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHalf(Alignment side, double shift) {
    return Transform.translate(
      offset: Offset(shift, 0),
      child: Transform.rotate(
        angle: shift * 0.004,
        child: ClipRect(
          child: Align(
            alignment: side,
            widthFactor: 0.5,
            child: const Image(
              image: _logo,
              width: _logoSize,
              height: _logoSize,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBelow() {
    const duration = Duration(milliseconds: 250);
    return Padding(
      padding: const EdgeInsets.all(AppSpace.xl),
      child: Column(
        spacing: AppSpace.lg,
        children: [
          AnimatedSlide(
            offset: Offset(0, _showsName ? 0 : 0.5),
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedOpacity(
              opacity: _showsName ? 1 : 0,
              duration: duration,
              child: Text(
                'AB POS',
                style: AppText.title.copyWith(letterSpacing: 2),
              ),
            ),
          ),
          if (_hasFailed) ...[
            Text(
              'start_failed'.tr,
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
            OutlinedButton(onPressed: _retry, child: Text('retry'.tr)),
          ] else if (_isIntroOver && !_isLoaded)
            // Only the first start takes this long.
            const SizedBox(width: 120, child: LinearProgressIndicator()),
        ],
      ),
    );
  }
}
