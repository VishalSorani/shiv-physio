import '../../../data/base_class/base_controller.dart';
import '../../../data/models/bill.dart';
import '../../../data/modules/bills_repository.dart';

/// The signed-in patient's bills shared by the doctor.
class MyBillsController extends BaseController {
  static const String listId = 'my_bills_list';

  final BillsRepository _billsRepository;

  MyBillsController(this._billsRepository);

  List<Bill> _bills = [];
  List<Bill> get bills => _bills;

  bool _loading = true;
  bool get loading => _loading;

  bool _failed = false;
  bool get failed => _failed;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('patient_my_bills');
    // ignore: discarded_futures
    loadBills();
  }

  Future<void> loadBills() async {
    try {
      _failed = false;
      _bills = await handleAsyncOperation(
        () => _billsRepository.getMyBills(),
        showLoading: false,
      );
    } catch (_) {
      _failed = true;
    } finally {
      _loading = false;
      update([listId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    // ignore: discarded_futures
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) {
      // ignore: discarded_futures
      loadBills();
    }
  }
}
