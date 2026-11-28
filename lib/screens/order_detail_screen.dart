import 'package:flutter/material.dart';
import '../services/woo_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_cached_image.dart';

class OrderDetailScreen extends StatefulWidget {
  final Map order;
  const OrderDetailScreen({super.key, required this.order});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Map _order;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _order = Map.from(widget.order);
    _refresh();
  }

  Future<void> _refresh() async {
    final id = int.tryParse('${_order['id']}');
    if (id == null || id <= 0) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final fresh = await WooService().fetchOrderById(id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (fresh.isNotEmpty) {
        _order = fresh;
      } else {
        _error = 'Could not refresh this order. Showing saved details.';
      }
    });
  }

  List<Map> _list(dynamic value) =>
      value is List ? value.whereType<Map>().toList() : [];
  double _amount(dynamic value) => double.tryParse('$value') ?? 0;
  String _text(dynamic value) => (value ?? '').toString().trim();
  String _money(dynamic value) {
    final currency = _text(_order['currency']);
    final symbol = currency == 'INR'
        ? '₹'
        : currency.isEmpty
        ? ''
        : '$currency ';
    return '$symbol${_amount(value).toStringAsFixed(2)}';
  }

  String _label(dynamic value) =>
      _text(value).replaceAll('-', ' ').replaceAll('_', ' ');
  String _date(dynamic value) {
    final date = DateTime.tryParse(_text(value));
    if (date == null) return _text(value);
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}, ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _row(String label, String value, {bool strong = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _section(String title, List<Widget> children) {
    final palette = context.appPalette;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _item(Map item) {
    final quantity = _amount(item['quantity']);
    final subtotal = _amount(item['subtotal']);
    final total = _amount(item['total']);
    final discount = subtotal - total;
    final image = item['image'];
    final imageUrl = image is Map ? _text(image['src']) : '';
    final metadata = _list(item['meta_data']).where((meta) {
      final key = _text(meta['key']);
      final value = meta['display_value'] ?? meta['value'];
      return key.isNotEmpty &&
          !key.startsWith('_') &&
          (value is String || value is num) &&
          _text(value).isNotEmpty;
    });
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (imageUrl.isNotEmpty) ...[
                SizedBox(
                  width: 64,
                  height: 64,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: AppCachedImage(url: imageUrl, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _text(item['name']),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text('Quantity: ${quantity.toStringAsFixed(0)}'),
                    if (_text(item['sku']).isNotEmpty)
                      Text('SKU: ${item['sku']}'),
                    for (final meta in metadata)
                      Text(
                        '${meta['display_key'] ?? meta['key']}: ${meta['display_value'] ?? meta['value']}',
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (quantity > 0)
            _row(
              'Unit price (before discount, excl. tax)',
              _money(subtotal / quantity),
            ),
          _row('Items subtotal (excl. tax)', _money(subtotal)),
          if (discount > 0)
            _row('Item discount (excl. tax)', '-${_money(discount)}'),
          _row('Item tax', _money(item['total_tax'])),
          _row(
            'Line total (incl. tax)',
            _money(total + _amount(item['total_tax'])),
            strong: true,
          ),
          const Divider(),
        ],
      ),
    );
  }

  Widget _address(String title, dynamic raw) {
    final address = raw is Map ? raw : <String, dynamic>{};
    final lines = [
      '${_text(address['first_name'])} ${_text(address['last_name'])}'.trim(),
      _text(address['company']),
      _text(address['address_1']),
      _text(address['address_2']),
      [
        _text(address['city']),
        _text(address['state']),
        _text(address['postcode']),
      ].where((s) => s.isNotEmpty).join(', '),
      _text(address['country']),
      _text(address['email']),
      _text(address['phone']),
    ].where((line) => line.isNotEmpty).toList();
    return _section(title, [
      SelectableText(
        lines.isEmpty ? 'Not provided for this order' : lines.join('\n'),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.appPalette;
    final items = _list(_order['line_items']);
    final coupons = _list(_order['coupon_lines']);
    final shipping = _list(_order['shipping_lines']);
    final refunds = _list(_order['refunds']);
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + _amount(item['subtotal']),
    );
    final pendingConfirmation = _list(_order['meta_data']).any(
      (meta) =>
          meta['key'] == 'app_payment_confirmation_pending' &&
          '${meta['value']}' == '1',
    );
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        title: Text('Order #${_order['number'] ?? _order['id'] ?? ''}'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh order',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(_error!),
              ),
            _section('Order overview', [
              _row(
                'Status',
                pendingConfirmation
                    ? 'Payment received, confirmation pending'
                    : _label(_order['status']),
                strong: true,
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8, bottom: 12),
                child: Text(
                  "Note: If your payment was deducted but the order status shows Failed or Cancelled, please don't worry. This can occasionally happen. Please contact Customer Care, who can verify the payment and manually update your order status.",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ),
              _row('Placed on', _date(_order['date_created'])),
              if (_text(_order['date_paid']).isNotEmpty)
                _row('Paid on', _date(_order['date_paid'])),
              if (_text(_order['date_completed']).isNotEmpty)
                _row('Completed on', _date(_order['date_completed'])),
              _row(
                'Products / total quantity',
                '${items.length} / ${items.fold<double>(0, (sum, item) => sum + _amount(item['quantity'])).toStringAsFixed(0)}',
              ),
            ]),
            _section('Products ordered', [
              if (items.isEmpty)
                const Text('Product details are not available.'),
              ...items.map(_item),
            ]),
            _section('Payment breakdown', [
              _row('Products subtotal (excl. tax)', _money(subtotal)),
              _row(
                'Discount (excl. tax)',
                '-${_money(_order['discount_total'])}',
              ),
              for (final coupon in coupons)
                _row(
                  'Coupon: ${_text(coupon['code'])}',
                  '${_money(coupon['discount'])} off (excl. tax)',
                ),
              if (coupons.isEmpty) _row('Coupon', 'No coupon applied'),
              if (_amount(_order['discount_tax']) > 0)
                _row('Tax saved on discount', _money(_order['discount_tax'])),
              const Text(
                'Coupon savings are included in the discount above.',
                style: TextStyle(fontSize: 12),
              ),
              _row('Shipping (excl. tax)', _money(_order['shipping_total'])),
              for (final fee in _list(_order['fee_lines']))
                _row(
                  '${fee['name'] ?? 'Fee'} (excl. tax)',
                  _money(fee['total']),
                ),
              _row(
                'Total tax (including shipping / fees)',
                _money(_order['total_tax']),
              ),
              for (final tax in _list(_order['tax_lines']))
                _row(
                  _text(tax['label']).isEmpty
                      ? 'Tax component'
                      : _text(tax['label']),
                  _money(
                    _amount(tax['tax_total']) +
                        _amount(tax['shipping_tax_total']),
                  ),
                ),
              const Divider(),
              _row('Order total', _money(_order['total']), strong: true),
            ]),
            if (refunds.isNotEmpty)
              _section('Refunds', [
                for (final refund in refunds)
                  _row(
                    'Refund #${refund['id']}${_text(refund['reason']).isEmpty ? '' : ': ${refund['reason']}'}',
                    _money(_amount(refund['total']).abs()),
                  ),
                _row(
                  'Total refunded',
                  _money(
                    refunds.fold<double>(
                      0,
                      (sum, refund) => sum + _amount(refund['total']).abs(),
                    ),
                  ),
                  strong: true,
                ),
              ]),
            _section('Payment & delivery', [
              _row(
                'Payment method',
                _text(_order['payment_method_title']).isEmpty
                    ? 'Not provided'
                    : _text(_order['payment_method_title']),
              ),
              if (_text(_order['transaction_id']).isNotEmpty)
                _row('Transaction ID', _text(_order['transaction_id'])),
              for (final method in shipping)
                _row('Shipping method', _text(method['method_title'])),
            ]),
            _address('Billing details', _order['billing']),
            _address('Shipping details', _order['shipping']),
            if (_text(_order['customer_note']).isNotEmpty)
              _section('Your order note', [
                SelectableText(_text(_order['customer_note'])),
              ]),
          ],
        ),
      ),
    );
  }
}
