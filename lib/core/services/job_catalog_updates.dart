import 'package:get/get.dart';

/// Signals a successful server write. Lists reload authoritative job metadata;
/// applicant counts are never incremented optimistically.
class JobCatalogUpdates {
  static final revision = 0.obs;
  static void applicationSaved() => revision.value++;
}
