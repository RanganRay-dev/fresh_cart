import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:fruit_vendor_app/services/api_services.dart';

class OrderScreen extends StatefulWidget {
  final String customerEmail; // Passed from logged-in user

  const OrderScreen({super.key, required this.customerEmail});

  @override
  _OrderScreenState createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final List<OrderItem> _orderItems = [];
  final _itemController = TextEditingController();
  final _qtyController = TextEditingController();
  final _rateController = TextEditingController();
  bool _isLoading = false;
  final _apiService = ERPNextApiService();

  void _addItem() {
    if (_itemController.text.isNotEmpty &&
        _qtyController.text.isNotEmpty &&
        _rateController.text.isNotEmpty) {
      setState(() {
        _orderItems.add(OrderItem(
          itemCode: _itemController.text,
          quantity: double.parse(_qtyController.text),
          rate: double.parse(_rateController.text),
        ));
        _itemController.clear();
        _qtyController.clear();
        _rateController.clear();
      });
    }
  }

  Future<void> _placeOrder() async {
    if (_orderItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.fillAllFields)),
      );
      return;
    }

    setState(() { _isLoading = true; });

    try {
      await _apiService.createFruitOrder(
        customer: widget.customerEmail,
        items: _orderItems.map((item) => item.toJson()).toList(),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Order placed successfully')),
      );
      Navigator.pop(context); // Return to previous screen
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.createAccount)),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _itemController,
              decoration: InputDecoration(labelText: 'Item Code (e.g., APPLE)'),
            ),
            TextField(
              controller: _qtyController,
              decoration: InputDecoration(labelText: 'Quantity'),
              keyboardType: TextInputType.number,
            ),
            TextField(
              controller: _rateController,
              decoration: InputDecoration(labelText: 'Rate (per unit)'),
              keyboardType: TextInputType.number,
            ),
            ElevatedButton(onPressed: _addItem, child: Text('Add Item')),
            Expanded(
              child: ListView.builder(
                itemCount: _orderItems.length,
                itemBuilder: (context, index) {
                  final item = _orderItems[index];
                  return ListTile(
                    title: Text('${item.itemCode} - ${item.quantity} @ ${item.rate}'),
                  );
                },
              ),
            ),
            _isLoading
                ? CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _placeOrder,
                    child: Text('Place Order'),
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

  OrderItem({required this.itemCode, required this.quantity, required this.rate});

  Map<String, dynamic> toJson() => {
        'itemCode': itemCode,
        'quantity': quantity,
        'rate': rate,
      };
}