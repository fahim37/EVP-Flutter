
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/features/company/data/model/company_details_model.dart';

import '../controller/company_details_controller.dart';
import '../controller/employee_screen_controller.dart';
import '../widget/company_invites_section.dart';
import 'connect_company_dialog_screen.dart';

class CompanyEmployeesScreen extends StatefulWidget {
  const CompanyEmployeesScreen({super.key});

  @override
  State<CompanyEmployeesScreen> createState() => _CompanyEmployeesScreenState();
}

class _CompanyEmployeesScreenState extends State<CompanyEmployeesScreen> {
  final CompanyDetailsController controller =
      Get.find<CompanyDetailsController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await controller.fetchEmployee();
    });
  }

  void _confirmRemoveRecruiter(String employeeId, String name) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text("Remove Recruiter"),
        content: Text(
          name.isNotEmpty
              ? "Are you sure you want to remove $name from your internal recruiters? Jobs they posted for you will stay with your company."
              : "Are you sure you want to remove this recruiter? Jobs they posted for you will stay with your company.",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.removeRecruiter(employeeId);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      appBar: AppBar(
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        backgroundColor: const Color(0xFF2B7FD0),
        title: const Text(
          "Internal Recruiters",
          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt, color: Colors.white),
            tooltip: 'Invite Internal Recruiter',
            onPressed: () => Get.to(() => const RecruiterDialogContent()),
          ),
        ],
      ),
      body: Column(
        children: [
          const CompanyInvitesSection(isCompany: true),
          Expanded(child: _recruiterList()),
        ],
      ),
    );
  }

  Widget _recruiterList() {
    return Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        final emp = controller.employee.value;

        if (emp == null || emp.employees.isEmpty) {
          return const Center(child: Text("No recruiters found"));
        }

        return Padding(
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicWidth(
            child: ExcludeSemantics(
              child: DataTable(
                headingRowColor: MaterialStateProperty.all(
                  Colors.grey.shade100,
                ),
                headingRowHeight: 48,
                dataRowHeight: 52,
                columnSpacing: 28,
                dividerThickness: 1,
                border: TableBorder(
                  horizontalInside: BorderSide(color: Colors.grey.shade300),
                ),

                /// -------- TABLE HEADERS --------
                columns: const [
                  DataColumn(
                    label: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        "Recruiter Name",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        "Role",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  DataColumn(
                    label: Center(
                      child: Text(
                        "Action",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                ],

                /// -------- TABLE ROWS --------
                rows: emp.employees.map((e) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            e.name,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            e.role,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      DataCell(
                        Center(
                          child: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 20,
                            ),
                            onPressed: () =>
                                _confirmRemoveRecruiter(e.id, e.name),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
            ),
          ),
        );
      });
  }
}
