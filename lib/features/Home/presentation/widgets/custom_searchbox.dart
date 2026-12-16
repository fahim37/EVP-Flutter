import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/app_search_bar.dart';
import '../../../job_listing/presentation/screens/job_listing_screen.dart';

class CustomSearchBox extends StatelessWidget {
  final String hintText;
  final VoidCallback? onTap;

  const CustomSearchBox({super.key, required this.hintText, this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppSearchBar(
      hintText: hintText,
      onTap: onTap ?? () => Get.to(() => const JobListingScreen()),
    );
  }
}
