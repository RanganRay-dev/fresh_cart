import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:fruit_vendor_app/services/api_services.dart';

class OrderScreen extends StatefulWidget {
  final String customerEmail;

  const OrderScreen({super.key, required this.customerEmail});

  @override
  OrderScreenState createState() => OrderScreenState();
}

class OrderScreenState extends State<OrderScreen> {
  final List<OrderItem> _orderItems = [];
  final _itemController = TextEditingController();
  final _qtyController = TextEditingController();
  final _rateController = TextEditingController();
  bool _isLoading = false;
  final _apiService = ERPNextApiService();

  @override
  void dispose() {
    _itemController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  void _addItem() {
    final l10n = AppLocalizations.of(context)!;
    final itemCode = _itemController.text.trim();
    final quantity = double.tryParse(_qtyController.text.trim());
    final rate = double.tryParse(_rateController.text.trim());

    if (itemCode.isEmpty ||
        quantity == null ||
        rate == null ||
        quantity <= 0 ||
        rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.invalidOrderItem)),
      );
      return;
    }

    setState(() {
      _orderItems.add(
        OrderItem(itemCode: itemCode, quantity: quantity, rate: rate),
      );
      _itemController.clear();
      _qtyController.clear();
      _rateController.clear();
    });
  }

  Future<void> _placeOrder() async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_orderItems.isEmpty) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.fillAllFields)),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await _apiService.createFruitOrder(
        customer: widget.customerEmail,
        items: _orderItems.map((item) => item.toJson()).toList(),
      );

      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.orderPlaced)),
      );
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.orderFailed)),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createOrder)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _itemController,
              decoration: InputDecoration(labelText: l10n.itemCode),
            ),
            TextField(
              controller: _qtyController,
              decoration: InputDecoration(labelText: l10n.quantity),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _rateController,
              decoration: InputDecoration(labelText: l10n.rate),
              keyboardType: TextInputType.number,
            ),
            ElevatedButton(onPressed: _addItem, child: Text(l10n.addItem)),
            Expanded(
              child: ListView.builder(
                itemCount: _orderItems.length,
                itemBuilder: (context, index) {
                  final item = _orderItems[index];
                  return ListTile(
                    title: Text(
                        '${item.itemCode} - ${item.quantity} @ ${item.rate}'),
                  );
                },
              ),
            ),
            _isLoading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _placeOrder,
                    child: Text(l10n.placeOrder),
                  ),
          ],
        ),
      ),
    );
  }
}

class OrderItem {
  final String itemCode;
  final double quantity;
  final double rate;

  OrderItem(
      {required this.itemCode, required this.quantity, required this.rate});

  Map<String, dynamic> toJson() => {
        'itemCode': itemCode,
        'quantity': quantity,
        'rate': rate,
      };
}
