import 'package:get/get.dart';

import '/data/models/content_item.dart';
import '/data/modules/content_repository.dart';
import '/screens/doctor_dashboard/content/upload_content_controller.dart';

class UploadContentBinding extends Bindings {
  /// Post to edit; a new post when null.
  final ContentItem? existing;

  UploadContentBinding({this.existing});

  @override
  void dependencies() {
    Get.put<UploadContentController>(
      UploadContentController(
        Get.find<ContentRepository>(),
        existing: existing,
      ),
    );
  }
}
