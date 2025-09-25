class InvoiceDataService {
  static final InvoiceDataService _instance = InvoiceDataService._internal();

  factory InvoiceDataService() {
    return _instance;
  }

  InvoiceDataService._internal();

  List<dynamic>? msItem;
  List<dynamic>? msExp;

  bool get isDataLoaded => msItem != null && msExp != null;

  void setData({required List<dynamic> item, required List<dynamic> exp}) {
    msItem = item;
    msExp = exp;
  }

  void clearData() {
    msItem = null;
    msExp = null;
  }
}
