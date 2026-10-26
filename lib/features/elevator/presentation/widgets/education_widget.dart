import 'package:flutter/material.dart';
import 'package:giveandtake/core/common/widgets/profile_education_entry.dart';

class EducationWidget extends StatelessWidget {
  const EducationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Education',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          ProfileEducationEntry(
            institution: 'Harvard University',
            qualification: 'Masters in Art Design',
            dates: 'Jun 2020 - April 2023 - 3 years',
          ),
          ProfileEducationEntry(
            institution: 'Harvard University',
            qualification: 'Masters in Art Design',
            dates: 'Jun 2020 - April 2023 - 3 years',
            showDivider: false,
          ),
        ],
      ),
    );
  }
}
