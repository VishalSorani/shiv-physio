import 'package:get/get.dart';

import '/data/modules/content_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/content/content_controller.dart';

class ContentBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<ContentController>(
      ContentController(
        Get.find<ContentRepository>(),
        Get.find<StorageService>(),
      ),
    );
  }
}
