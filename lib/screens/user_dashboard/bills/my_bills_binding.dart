import 'package:get/get.dart';

import '../../../data/modules/bills_repository.dart';
import 'my_bills_controller.dart';

class MyBillsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MyBillsController>(
      () => MyBillsController(Get.find<BillsRepository>()),
    );
  }
}
