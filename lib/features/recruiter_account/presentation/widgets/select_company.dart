import 'package:flutter/material.dart';
import 'package:flutx_core/flutx_core.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/theme/input_decoration_extensions.dart';
import '../../data/models/get_company_response_model.dart';
import '../controller/recruiter_controller.dart';

class CompanyDropdown extends StatelessWidget {
  final RecruiterController controller = Get.find<RecruiterController>();

  CompanyDropdown({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const CircularProgressIndicator();
      }

      if (controller.companies.isEmpty) {
        return const Text('No company found');
      }

      return DropdownButtonFormField<GetCompanyResponseModel>(
        decoration: context.primaryInputDecoration.copyWith(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        hint: const Text(
          'Select Company',
          style: TextStyle(
            color: Color(0xFF787878),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
        ),
        initialValue: controller.companies.firstWhereOrNull(
          (company) => company.id == controller.selectedCompany.value,
        ),
        onChanged: (value) {
          if (value == null) return;
          DPrint.log("Select Company Drop -> ${value.id}");
          controller.selectedCompany.value = value.id;
        },
        items: controller.companies.map((company) {
          final logoUri = Uri.tryParse(company.clogo.trim());
          final hasNetworkLogo =
              logoUri != null &&
              (logoUri.scheme == 'http' || logoUri.scheme == 'https') &&
              logoUri.host.isNotEmpty;

          return DropdownMenuItem(
            value: company,
            child: SizedBox(
              width: 200,
              height: 50,
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundImage: hasNetworkLogo
                        ? NetworkImage(company.clogo.trim())
                        : null,
                    radius: 15,
                    child: hasNetworkLogo
                        ? null
                        : const Icon(Icons.business, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(company.cname, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      );
    });
  }
}
