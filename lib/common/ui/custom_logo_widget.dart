import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:spensr/localization/assets_localized_strings.dart';

class CustomLogoWidget extends StatelessWidget {
  final double size;

  const CustomLogoWidget({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: Colors.transparent),
      child: SvgPicture.asset(AssetStrings.logo, fit: BoxFit.fill),
    );
  }
}

class CustomLogoHorizontalWidget extends StatelessWidget {
  final double size;

  const CustomLogoHorizontalWidget({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      decoration: BoxDecoration(color: Colors.transparent),
      child: SvgPicture.asset(
        'assets/svg/logo-horizontal.svg',
        fit: BoxFit.fitHeight,
      ),
    );
  }
}
