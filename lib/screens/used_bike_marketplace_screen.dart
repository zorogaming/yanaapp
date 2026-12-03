import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart' as url;
import '../data/india_bike_catalog.dart';
import '../services/auth_service.dart';
import '../services/used_bike_marketplace_api.dart';

const _lime = Color(0xFFC6FF00);
const _bg = Color(0xFF080909);

class _MarketplaceDisclaimer extends StatelessWidget {
  const _MarketplaceDisclaimer();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFF1D1B14),
      border: Border.all(color: const Color(0xFF6A5C2A)),
      borderRadius: BorderRadius.circular(14),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, color: _lime, size: 20),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Important note: We only help buyers and sellers connect by '
            'sharing their contact details. We do not inspect or guarantee '
            'a bike’s condition. Any damage, defect, or other issue is the '
            'responsibility of the buyer and seller; we are not responsible '
            'for it.',
            style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
          ),
        ),
      ],
    ),
  );
}

class UsedBikeMarketplaceScreen extends StatefulWidget {
  const UsedBikeMarketplaceScreen({super.key});
  @override
  State<UsedBikeMarketplaceScreen> createState() => _MarketplaceState();
}

class _MarketplaceState extends State<UsedBikeMarketplaceScreen> {
  late Future<List<Map<String, dynamic>>> _list = UsedBikeMarketplaceApi
      .instance
      .browse(filters: const {'per_page': '30'});
  final _search = TextEditingController();
  final _cityFilter = TextEditingController();
  final _modelFilter = TextEditingController();
  String _sortBy = 'newest';

  @override
  void dispose() {
    _search.dispose();
    _cityFilter.dispose();
    _modelFilter.dispose();
    super.dispose();
  }

  Future<void> _loadListings() async {
    setState(() {
      _list = UsedBikeMarketplaceApi.instance.browse(
        filters: {
          'per_page': '30',
          if (_cityFilter.text.trim().isNotEmpty)
            'city': _cityFilter.text.trim(),
          if (_modelFilter.text.trim().isNotEmpty)
            'model': _modelFilter.text.trim(),
        },
      );
    });
  }

  Future<void> _openFilters() async {
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF191B1B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          18,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter bikes',
                style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _cityFilter,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Filter by city',
                  hintText: 'e.g. Jaipur',
                  prefixIcon: Icon(Icons.location_city_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _modelFilter,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Filter by model',
                  hintText: 'e.g. Classic 350',
                  prefixIcon: Icon(Icons.two_wheeler_rounded),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      _cityFilter.clear();
                      _modelFilter.clear();
                      Navigator.pop(sheetContext, true);
                    },
                    child: const Text('Clear filters'),
                  ),
                  const Spacer(),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _lime,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: const Text('Apply filters'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (applied == true && mounted) _loadListings();
  }

  double _priceValue(Map<String, dynamic> row) =>
      double.tryParse(
        (row['price'] ?? '').toString().replaceAll(RegExp(r'[^0-9.]'), ''),
      ) ??
      0;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    appBar: AppBar(
      title: const Text('Buy a Bike'),
      backgroundColor: _bg,
      actions: [
        IconButton(onPressed: _loadListings, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search brand, model or city',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white10,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openFilters,
                  icon: const Icon(Icons.filter_alt_outlined),
                  label: Text(
                    _cityFilter.text.trim().isEmpty &&
                            _modelFilter.text.trim().isEmpty
                        ? 'City / Model'
                        : 'Filters applied',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.white10,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _sortBy,
                      dropdownColor: const Color(0xFF191B1B),
                      icon: const Icon(Icons.sort_rounded, color: _lime),
                      items: const [
                        DropdownMenuItem(
                          value: 'newest',
                          child: Text('Newest'),
                        ),
                        DropdownMenuItem(
                          value: 'price_low',
                          child: Text('Price: Low to High'),
                        ),
                        DropdownMenuItem(
                          value: 'price_high',
                          child: Text('Price: High to Low'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _sortBy = value);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _MarketplaceDisclaimer(),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _list,
            builder: (c, s) {
              if (s.connectionState != ConnectionState.done)
                return const Center(
                  child: CircularProgressIndicator(color: _lime),
                );
              if (s.hasError)
                return Center(
                  child: Text(
                    'Could not load bikes\n${s.error}',
                    textAlign: TextAlign.center,
                  ),
                );
              final rows = (s.data ?? [])
                  .where(
                    (e) => '${e['brand']} ${e['model']} ${e['city']}'
                        .toLowerCase()
                        .contains(_search.text.toLowerCase()),
                  )
                  .toList();
              if (_sortBy == 'price_low') {
                rows.sort((a, b) => _priceValue(a).compareTo(_priceValue(b)));
              } else if (_sortBy == 'price_high') {
                rows.sort((a, b) => _priceValue(b).compareTo(_priceValue(a)));
              }
              if (rows.isEmpty)
                return const Center(child: Text('No bikes found'));
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: rows.length,
                itemBuilder: (c, i) => _BikeTile(row: rows[i]),
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _BikeTile extends StatelessWidget {
  final Map<String, dynamic> row;
  const _BikeTile({required this.row});
  @override
  Widget build(BuildContext context) {
    final photos = (row['photos'] as List?) ?? [];
    final image = photos.isEmpty ? '' : photos.first.toString();
    return Card(
      color: const Color(0xFF191B1B),
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => _BikeDetails(row: row)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.55,
              child: image.isEmpty
                  ? const Icon(Icons.two_wheeler, size: 72, color: _lime)
                  : Image.network(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.two_wheeler, size: 72, color: _lime),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${row['brand']} ${row['model']}',
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${row['manufacturing_year']} • ${row['km']} km • ${row['city']}',
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '₹${row['price']}',
                    style: const TextStyle(
                      color: _lime,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BikeDetails extends StatefulWidget {
  final Map<String, dynamic> row;
  const _BikeDetails({required this.row});
  @override
  State<_BikeDetails> createState() => _BikeDetailsState();
}

class _BikeDetailsState extends State<_BikeDetails> {
  Map<String, dynamic>? data;
  bool loading = true;
  int page = 0;
  bool _favorite = false;
  late final PageController pc = PageController();
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await UsedBikeMarketplaceApi.instance.details(
        int.tryParse('${widget.row['id']}') ?? 0,
      );
      if (mounted) setState(() => data = d);
    } catch (_) {}
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = data ?? widget.row;
    final photos = ((d['photos'] as List?) ?? [])
        .map((e) => e.toString())
        .toList();
    final phone = '${d['mobile'] ?? ''}';
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        title: const Text('Bike Details'),
        titleSpacing: 4,
        actions: [
          IconButton(
            tooltip: 'Share bike',
            onPressed: () => url.launchUrl(
              Uri.parse(
                'https://wa.me/?text=' +
                    Uri.encodeComponent(
                      d['brand'].toString() +
                          ' ' +
                          d['model'].toString() +
                          ' • ₹' +
                          d['price'].toString() +
                          ' • ' +
                          d['city'].toString(),
                    ),
              ),
            ),
            icon: const Icon(Icons.ios_share_rounded),
          ),
          IconButton(
            tooltip: 'Save bike',
            onPressed: () => setState(() => _favorite = !_favorite),
            icon: Icon(
              _favorite
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: _favorite ? _lime : Colors.white,
              size: 27,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 22),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: AspectRatio(
              aspectRatio: 1.2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    controller: pc,
                    itemCount: photos.isEmpty ? 1 : photos.length,
                    onPageChanged: (i) => setState(() => page = i),
                    itemBuilder: (c, i) => photos.isEmpty
                        ? const Icon(Icons.two_wheeler, size: 80, color: _lime)
                        : Image.network(
                            photos[i],
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.two_wheeler,
                              size: 80,
                              color: _lime,
                            ),
                          ),
                  ),
                  if (photos.isNotEmpty)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(.72),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          '${page + 1} / ${photos.length}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (photos.length > 1)
            SizedBox(
              height: 86,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                itemBuilder: (c, i) => GestureDetector(
                  onTap: () => pc.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  ),
                  child: Container(
                    width: 94,
                    margin: const EdgeInsets.all(5),
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: i == page ? _lime : Colors.white24,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.network(photos[i], fit: BoxFit.cover),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            '${d['brand']} ${d['model']}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          Text(
            '₹${d['price']}  •  ${d['city']}',
            style: const TextStyle(
              color: _lime,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _detailSection('Bike Information', [
            _entry(d, 'Variant', 'variant'),
            _entry(d, 'Manufacturing Year', 'manufacturing_year'),
            _entry(d, 'Registration Year', 'registration_year'),
            _entry(d, 'Registration State', 'registration_state'),
            _entry(d, 'Kilometres Driven', 'km', suffix: ' km'),
            _entry(d, 'Fuel Type', 'fuel_type'),
            _entry(d, 'Transmission', 'transmission'),
            _entry(d, 'Colour', 'colour'),
            _entry(d, 'Previous Owners', 'previous_owners'),
          ]),
          _detailSection('Condition & Documents', [
            _entry(d, 'Condition', 'condition'),
            _entry(d, 'Engine Condition', 'engine_condition'),
            _entry(d, 'Accident History', 'accident_history'),
            _entry(d, 'Insurance Validity', 'insurance_validity'),
            _entry(d, 'Insurance Type', 'insurance_type'),
            _entry(d, 'RC Available', 'rc_available'),
            _entry(d, 'PUC Available', 'puc_available'),
            _entry(d, 'Loan Pending', 'loan_pending'),
            _entry(d, 'Service History', 'service_history'),
            _entry(d, 'Modifications', 'modifications'),
          ]),
          _detailSection('Price & Sale', [
            _entry(d, 'Original On-Road Price', 'original_price', prefix: '₹'),
            _entry(d, 'Price Negotiable', 'negotiable'),
            _entry(d, 'Finance Pending', 'finance_pending'),
            _entry(d, 'Reason for Selling', 'reason'),
            _entry(d, 'Description', 'description'),
          ]),
          _detailSection('Seller & Location', [
            _entry(d, 'Seller Type', 'seller_type'),
            _entry(d, 'State', 'state'),
            _entry(d, 'City', 'city'),
            _entry(d, 'Area', 'area'),
            _entry(d, 'WhatsApp', 'whatsapp'),
            _entry(d, 'Email', 'email'),
          ]),
          const Text(
            'Registration number is kept private.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 16),
          const Text(
            'Seller Contact',
            style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF191B1B),
              border: Border.all(color: Colors.white24),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Colors.white12,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        loading
                            ? 'Loading contact…'
                            : phone.isEmpty
                            ? 'Seller contact unavailable'
                            : '${d['seller_name'] ?? 'Seller'}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        phone.isEmpty
                            ? 'Contact the seller directly. No payment required.'
                            : phone,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Contact the seller directly. No payment is required.',
            style: TextStyle(color: Colors.white60, fontSize: 13),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: phone.isEmpty
            ? Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: TextButton(
                  onPressed: _load,
                  child: const Text(
                    'RETRY CONTACT',
                    style: TextStyle(color: _lime, fontWeight: FontWeight.w800),
                  ),
                ),
              )
            : Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(
                  color: _bg,
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _lime,
                          foregroundColor: Colors.black,
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: () =>
                            url.launchUrl(Uri.parse('tel:' + phone)),
                        icon: const Icon(Icons.call_rounded),
                        label: const Text(
                          'CALL NOW',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: _lime, width: 1.5),
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: () {
                          final number = (d['whatsapp'] ?? phone)
                              .toString()
                              .replaceAll(RegExp(r'[^0-9]'), '');
                          url.launchUrl(Uri.parse('https://wa.me/' + number));
                        },
                        icon: const Icon(Icons.chat_rounded, color: _lime),
                        label: const Text(
                          'WHATSAPP',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  MapEntry<String, String> _entry(
    Map<String, dynamic> source,
    String label,
    String key, {
    String prefix = '',
    String suffix = '',
  }) {
    final value = (source[key] ?? '').toString().trim();
    return MapEntry(label, value.isEmpty ? '' : '$prefix$value$suffix');
  }

  Widget _detailSection(String title, List<MapEntry<String, String>> entries) {
    final visible = entries.where((entry) {
      final value = entry.value.trim();
      return value.isNotEmpty && value.toLowerCase() != 'null';
    }).toList();
    if (visible.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: visible.map((entry) {
              if (entry.key == 'Reason for Selling' ||
                  entry.key == 'Description' ||
                  entry.key == 'Modifications') {
                return SizedBox(
                  width: MediaQuery.sizeOf(context).width - 32,
                  child: _longSpec(entry.key, entry.value),
                );
              }
              return _spec(entry.key, entry.value);
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _longSpec(String title, String value) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF202222), Color(0xFF171919)],
      ),
      border: Border.all(color: Colors.white24),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  Widget _spec(String title, String value) {
    final icon = switch (title) {
      'Year' ||
      'Manufacturing Year' ||
      'Registration Year' ||
      'Insurance Validity' => Icons.calendar_month_rounded,
      'Driven' || 'Kilometres Driven' => Icons.speed_rounded,
      'Seller' || 'Seller Type' => Icons.person_outline_rounded,
      'Location' ||
      'State' ||
      'City' ||
      'Area' ||
      'Registration State' => Icons.location_on_outlined,
      'Fuel' || 'Fuel Type' => Icons.local_gas_station_outlined,
      'Transmission' => Icons.settings_rounded,
      'Colour' => Icons.palette_outlined,
      'Previous Owners' => Icons.people_outline_rounded,
      'Condition' || 'Engine Condition' => Icons.build_circle_outlined,
      'Insurance Type' ||
      'RC Available' ||
      'PUC Available' => Icons.verified_user_outlined,
      'Accident History' => Icons.warning_amber_rounded,
      'Loan Pending' || 'Finance Pending' => Icons.account_balance_outlined,
      'Service History' => Icons.handyman_outlined,
      'Modifications' => Icons.tune_rounded,
      'Original On-Road Price' ||
      'Price Negotiable' => Icons.currency_rupee_rounded,
      'Reason for Selling' || 'Description' => Icons.notes_rounded,
      'WhatsApp' => Icons.chat_rounded,
      'Email' => Icons.email_outlined,
      _ => Icons.auto_awesome_outlined,
    };
    return Container(
      width: (MediaQuery.sizeOf(context).width - 48) / 2,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF202222), Color(0xFF171919)],
        ),
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: Colors.white),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class UsedBikeSellScreen extends StatefulWidget {
  const UsedBikeSellScreen({super.key});
  @override
  State<UsedBikeSellScreen> createState() => _SellState();
}

class _SellState extends State<UsedBikeSellScreen> {
  final form = GlobalKey<FormState>();
  final fields = <String>[
    'brand',
    'model',
    'variant',
    'manufacturing_year',
    'registration_year',
    'registration_state',
    'registration_number',
    'km',
    'fuel_type',
    'transmission',
    'colour',
    'previous_owners',
    'condition',
    'engine_condition',
    'accident_history',
    'insurance_validity',
    'insurance_type',
    'rc_available',
    'puc_available',
    'loan_pending',
    'service_history',
    'modifications',
    'reason',
    'price',
    'original_price',
    'negotiable',
    'finance_pending',
    'seller_name',
    'mobile',
    'whatsapp',
    'email',
    'state',
    'city',
    'area',
    'seller_type',
  ];
  final values = <String, TextEditingController>{};
  final _dropdownSelection = <String, String?>{};
  final photos = <XFile>[];
  bool busy = false;
  bool _isAdmin = false;
  int step = 0;
  static const _stepTitles = [
    'Bike Info',
    'Details',
    'Photos',
    'Price',
    'Contact',
    'Review',
  ];
  static const _stepFields = [
    [
      'brand',
      'model',
      'variant',
      'manufacturing_year',
      'registration_year',
      'registration_state',
      'registration_number',
      'km',
      'fuel_type',
      'transmission',
    ],
    [
      'colour',
      'previous_owners',
      'condition',
      'engine_condition',
      'accident_history',
      'insurance_validity',
      'insurance_type',
      'rc_available',
      'puc_available',
      'loan_pending',
      'service_history',
      'modifications',
      'reason',
    ],
    <String>[],
    ['price', 'original_price', 'negotiable', 'finance_pending'],
    [
      'seller_name',
      'mobile',
      'whatsapp',
      'email',
      'state',
      'city',
      'area',
      'seller_type',
    ],
    <String>[],
  ];
  List<String> get _visibleFields => _stepFields[step];
  @override
  void initState() {
    super.initState();
    _loadAdminState();
    for (final f in fields) {
      values[f] = TextEditingController();
    }
  }

  Future<void> _loadAdminState() async {
    final isAdmin = await AuthService().isPrivilegedAdmin();
    if (!mounted) return;
    setState(() => _isAdmin = isAdmin);
  }

  @override
  void dispose() {
    for (final c in values.values) c.dispose();
    super.dispose();
  }

  void _fillSample() {
    const sample = {
      'brand': 'Honda',
      'model': 'Shine 125',
      'variant': '125 Disc',
      'manufacturing_year': '2021',
      'registration_year': '2021',
      'registration_state': 'Delhi',
      'registration_number': 'DL8CAF1234',
      'km': '18500',
      'fuel_type': 'Petrol',
      'transmission': 'Manual',
      'colour': 'Black',
      'previous_owners': '1',
      'condition': 'Used - Good',
      'engine_condition': 'Excellent',
      'accident_history': 'No',
      'insurance_validity': '2026',
      'insurance_type': 'Comprehensive',
      'rc_available': 'Yes',
      'puc_available': 'Yes',
      'loan_pending': 'No',
      'service_history': 'Available',
      'modifications': 'None',
      'reason': 'Upgrading to a new bike',
      'price': '65000',
      'original_price': '95000',
      'negotiable': 'Yes',
      'finance_pending': 'No',
      'seller_name': 'Test Seller',
      'mobile': '9876543210',
      'whatsapp': '9876543210',
      'email': 'seller@example.com',
      'state': 'Delhi',
      'city': 'New Delhi',
      'area': 'Dwarka',
      'seller_type': 'Individual',
    };
    for (final entry in sample.entries) {
      values[entry.key]!.text = entry.value;
    }
    _dropdownSelection.clear();
    setState(() => step = 0);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sample details filled. Add photos before submitting.'),
      ),
    );
  }

  Future<void> _pickPhotos() async {
    if (photos.length >= 10) return;
    final selected = await ImagePicker().pickMultiImage(
      imageQuality: 82,
      maxWidth: 1800,
      limit: 10 - photos.length,
    );
    if (mounted)
      setState(() => photos.addAll(selected.take(10 - photos.length)));
  }

  bool _isRequired(String key) => const {
    'brand',
    'model',
    'manufacturing_year',
    'registration_year',
    'registration_state',
    'registration_number',
    'km',
    'fuel_type',
    'transmission',
    'price',
    'seller_name',
    'mobile',
    'state',
    'city',
  }.contains(key);

  String _fieldLabel(String key) {
    const labels = {
      'brand': 'Brand',
      'model': 'Model',
      'variant': 'Variant',
      'manufacturing_year': 'Manufacturing Year',
      'registration_year': 'Registration Year',
      'registration_state': 'Registration State',
      'registration_number': 'Registration Number (Private)',
      'km': 'Kilometres Driven',
      'fuel_type': 'Fuel Type',
      'transmission': 'Transmission',
      'previous_owners': 'Previous Owners',
      'engine_condition': 'Engine Condition',
      'accident_history': 'Accident History',
      'insurance_validity': 'Insurance Validity',
      'insurance_type': 'Insurance Type',
      'rc_available': 'RC Available',
      'puc_available': 'PUC Available',
      'loan_pending': 'Loan Pending',
      'service_history': 'Service History',
      'modifications': 'Modifications',
      'reason': 'Reason for Selling',
      'original_price': 'Original On-Road Price',
      'finance_pending': 'Finance Pending',
      'seller_name': 'Your Name',
      'mobile': 'Mobile Number',
      'whatsapp': 'WhatsApp Number',
      'seller_type': 'Seller Type',
    };
    return labels[key] ??
        key
            .replaceAll('_', ' ')
            .split(' ')
            .map(
              (word) => word.isEmpty
                  ? word
                  : word[0].toUpperCase() + word.substring(1),
            )
            .join(' ');
  }

  List<String>? _optionsFor(String key) {
    switch (key) {
      case 'brand':
        return indiaBikeCatalog.keys.where((brand) => brand != 'Other').toList()
          ..sort();
      case 'model':
        final brand = values['brand']?.text.trim();
        if (brand == null || brand.isEmpty || brand == 'Other') return null;
        return indiaBikeCatalog[brand];
      case 'variant':
        return const ['Standard', 'Drum', 'Disc', 'ABS', 'Deluxe', 'Other'];
      case 'manufacturing_year':
      case 'registration_year':
        return List.generate(
          DateTime.now().year - 1989,
          (index) => (DateTime.now().year - index).toString(),
        );
      case 'registration_state':
      case 'state':
        return const [
          'Andhra Pradesh',
          'Assam',
          'Bihar',
          'Chandigarh',
          'Chhattisgarh',
          'Delhi',
          'Goa',
          'Gujarat',
          'Haryana',
          'Himachal Pradesh',
          'Jammu and Kashmir',
          'Jharkhand',
          'Karnataka',
          'Kerala',
          'Madhya Pradesh',
          'Maharashtra',
          'Odisha',
          'Punjab',
          'Rajasthan',
          'Tamil Nadu',
          'Telangana',
          'Uttar Pradesh',
          'Uttarakhand',
          'West Bengal',
        ];
      case 'fuel_type':
        return const ['Petrol', 'Diesel', 'Electric', 'CNG'];
      case 'transmission':
        return const ['Manual', 'Automatic'];
      case 'condition':
        return const ['Excellent', 'Very Good', 'Good', 'Fair'];
      case 'rc_available':
      case 'puc_available':
      case 'loan_pending':
      case 'negotiable':
      case 'finance_pending':
        return const ['Yes', 'No'];
      case 'seller_type':
        return const ['Individual', 'Dealer'];
      case 'insurance_type':
        return const [
          'Comprehensive',
          'Third Party',
          'Expired',
          'Not Available',
        ];
      case 'previous_owners':
        return const ['1', '2', '3', '4 or more'];
      default:
        return null;
    }
  }

  IconData _fieldIcon(String key) => switch (key) {
    'brand' || 'model' || 'variant' => Icons.two_wheeler_rounded,
    'manufacturing_year' => Icons.calendar_month_outlined,
    'registration_year' => Icons.event_available_outlined,
    'registration_state' ||
    'state' ||
    'city' ||
    'area' => Icons.location_on_outlined,
    'registration_number' => Icons.badge_outlined,
    'km' => Icons.speed_rounded,
    'fuel_type' => Icons.local_gas_station_outlined,
    'transmission' => Icons.settings_outlined,
    'price' || 'original_price' => Icons.currency_rupee_rounded,
    'mobile' || 'whatsapp' => Icons.phone_outlined,
    'seller_name' => Icons.person_outline_rounded,
    'email' => Icons.email_outlined,
    _ => Icons.tune_rounded,
  };

  String _fieldHint(String key) => switch (key) {
    'brand' => 'Select brand',
    'model' => 'Select model',
    'variant' => 'Select variant',
    'manufacturing_year' || 'registration_year' => 'Select year',
    'registration_state' => 'Select state',
    'registration_number' => 'e.g. RJ14AB1234',
    'km' => 'e.g. 18,500',
    'fuel_type' => 'Select fuel type',
    'transmission' => 'Select transmission',
    'price' => 'Enter asking price',
    'mobile' || 'whatsapp' => '10-digit mobile number',
    _ => 'Enter ' + _fieldLabel(key).toLowerCase(),
  };

  Widget _fieldRow(String key) {
    final controller = values[key]!;
    final originalOptions = _optionsFor(key);
    final waitingForBrand =
        key == 'model' &&
        (values['brand']?.text.trim().isEmpty ?? true) &&
        _dropdownSelection['brand'] != 'Other';
    final options = originalOptions == null
        ? null
        : [...originalOptions, if (!originalOptions.contains('Other')) 'Other'];
    final dropdownValue = options == null
        ? null
        : _dropdownSelection[key] ??
              (options.contains(controller.text)
                  ? controller.text
                  : controller.text.isNotEmpty
                  ? 'Other'
                  : null);
    final isCustomValue = options != null && dropdownValue == 'Other';
    final keyboard =
        const {
          'price',
          'original_price',
          'km',
          'mobile',
          'manufacturing_year',
          'registration_year',
          'previous_owners',
        }.contains(key)
        ? TextInputType.number
        : key == 'email'
        ? TextInputType.emailAddress
        : TextInputType.text;
    return Container(
      constraints: const BoxConstraints(minHeight: 65),
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1C1E1E), Color(0xFF111313)],
        ),
        border: Border.all(color: const Color(0xFF595D5D)),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Icon(_fieldIcon(key), size: 25, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Text(
              _fieldLabel(key) + (_isRequired(key) ? ' *' : ''),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13.5,
                height: 1.15,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: options == null
                ? TextFormField(
                    controller: controller,
                    enabled: !waitingForBrand,
                    keyboardType: keyboard,
                    textCapitalization: key == 'registration_number'
                        ? TextCapitalization.characters
                        : TextCapitalization.words,
                    validator: _isRequired(key)
                        ? (value) => value == null || value.trim().isEmpty
                              ? 'Required'
                              : null
                        : null,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: waitingForBrand
                          ? 'Select brand first'
                          : _fieldHint(key),
                      hintStyle: const TextStyle(
                        color: Colors.white60,
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      suffixText: key == 'km' ? 'km' : null,
                      suffixStyle: const TextStyle(color: Colors.white70),
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        value: dropdownValue,
                        isExpanded: true,
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: Colors.white,
                          size: 25,
                        ),
                        dropdownColor: const Color(0xFF202222),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: _fieldHint(key),
                          hintStyle: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                        ),
                        items: options
                            .map(
                              (option) => DropdownMenuItem<String>(
                                value: option,
                                child: Text(
                                  option,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() {
                            _dropdownSelection[key] = value;
                            controller.text = value == 'Other' ? '' : value;
                            if (key == 'brand') {
                              values['model']!.clear();
                              _dropdownSelection.remove('model');
                            }
                          });
                        },
                      ),
                      if (isCustomValue)
                        TextFormField(
                          controller: controller,
                          keyboardType: keyboard,
                          textCapitalization: TextCapitalization.words,
                          validator: _isRequired(key)
                              ? (value) => value == null || value.trim().isEmpty
                                    ? 'Please enter a custom value'
                                    : null
                              : null,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Type your ' + _fieldLabel(key).toLowerCase(),
                            hintStyle: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final requiredFields = [
      'brand',
      'model',
      'manufacturing_year',
      'registration_year',
      'registration_state',
      'registration_number',
      'km',
      'fuel_type',
      'transmission',
      'price',
      'seller_name',
      'mobile',
      'state',
      'city',
    ];
    final missing = requiredFields
        .where((key) => values[key]!.text.trim().isEmpty)
        .toList();
    if (missing.isNotEmpty) {
      final key = missing.first;
      final target = _stepFields.indexWhere((group) => group.contains(key));
      setState(() => step = target < 0 ? 0 : target);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please complete ' + key.replaceAll('_', ' '))),
      );
      return;
    }
    if (!form.currentState!.validate()) return;
    if (photos.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 5 bike photos')),
      );
      return;
    }
    setState(() => busy = true);
    try {
      final urls = <String>[];
      for (final p in photos) {
        urls.add(
          await UsedBikeMarketplaceApi.instance.uploadPhoto(File(p.path)),
        );
      }
      final payload = <String, dynamic>{
        for (final e in values.entries) e.key: e.value.text.trim(),
        'photos': urls,
      };
      await UsedBikeMarketplaceApi.instance.submitListing(payload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bike submitted for review')),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not submit: $e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    appBar: AppBar(
      backgroundColor: _bg,
      toolbarHeight: 124,
      flexibleSpace: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/sale/used_bikes_sell_header.png',
            fit: BoxFit.cover,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.black.withOpacity(.38),
                  Colors.black.withOpacity(.08),
                  Colors.transparent,
                ],
                stops: const [0, .53, 1],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF080909), Colors.transparent],
                stops: [0, .42],
              ),
            ),
          ),
        ],
      ),
      title: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sell Your Bike',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
          ),
          SizedBox(height: 2),
          Text(
            'List your bike and reach genuine buyers',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white70,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      actions: [
        if (_isAdmin)
          TextButton.icon(
            onPressed: _fillSample,
            icon: const Icon(Icons.science_outlined, color: _lime, size: 19),
            label: const Text(
              'Test',
              style: TextStyle(color: _lime, fontWeight: FontWeight.w800),
            ),
          ),
      ],
    ),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _MarketplaceDisclaimer(),
          const SizedBox(height: 16),
          Row(
            children: [
              Text(
                'Step ' + (step + 1).toString() + ' of 6',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              const Text('•', style: TextStyle(color: _lime, fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step == 0 ? 'Bike Information' : _stepTitles[step],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: (step + 1) / 6,
              minHeight: 5,
              backgroundColor: Colors.white12,
              color: _lime,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 62,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              itemBuilder: (context, index) => SizedBox(
                width: MediaQuery.sizeOf(context).width / 6.2,
                child: Row(
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 31,
                          height: 31,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: index <= step ? _lime : Colors.transparent,
                            border: Border.all(
                              color: index <= step ? _lime : Colors.white54,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            (index + 1).toString(),
                            style: TextStyle(
                              color: index <= step
                                  ? Colors.black
                                  : Colors.white70,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _stepTitles[index],
                          style: TextStyle(
                            color: index == step ? _lime : Colors.white70,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                    if (index < 5)
                      Expanded(
                        child: Container(
                          height: 2,
                          margin: const EdgeInsets.only(
                            left: 7,
                            right: 7,
                            bottom: 18,
                          ),
                          color: index < step ? _lime : Colors.white30,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (step == 2) ...[
            const Text(
              'Show every angle',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            const Text(
              'Add at least 5 clear photos. Images are compressed to WebP before upload.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 9,
                mainAxisSpacing: 9,
              ),
              itemCount: photos.length + (photos.length < 10 ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == photos.length) {
                  return InkWell(
                    onTap: _pickPhotos,
                    borderRadius: BorderRadius.circular(15),
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF191B1B),
                        border: Border.all(color: _lime),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: _lime,
                            size: 29,
                          ),
                          SizedBox(height: 5),
                          Text('Add photo', style: TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Image.file(
                        File(photos[index].path),
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: InkWell(
                        onTap: () => setState(() => photos.removeAt(index)),
                        child: const CircleAvatar(
                          radius: 13,
                          backgroundColor: Colors.black87,
                          child: Icon(Icons.close, size: 16),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              photos.length.toString() + ' of 10 photos • minimum 5',
              style: TextStyle(
                color: photos.length >= 5 ? _lime : Colors.white60,
              ),
            ),
          ],
          if (step == 5) ...[
            const Text(
              'Review your listing',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Text(
              'No payment is required. Interested buyers contact you directly.',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 12),
            Text(
              values['brand']!.text +
                  ' ' +
                  values['model']!.text +
                  '  •  ₹' +
                  values['price']!.text,
              style: const TextStyle(
                color: _lime,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              values['city']!.text +
                  ', ' +
                  values['state']!.text +
                  '  •  ' +
                  photos.length.toString() +
                  ' photos',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
          ],
          ..._visibleFields.map(_fieldRow),
          if (step == 2) const SizedBox(height: 12),
          if (step == 2)
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      final result = await ImagePicker().pickMultiImage(
                        imageQuality: 82,
                        maxWidth: 1800,
                        limit: 10 - photos.length,
                      );
                      if (mounted)
                        setState(
                          () => photos.addAll(result.take(10 - photos.length)),
                        );
                    },
              icon: const Icon(Icons.photo_library),
              label: Text('Add photos (${photos.length}/10, minimum 5)'),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (step > 0) ...[
                SizedBox(
                  height: 52,
                  width: 54,
                  child: OutlinedButton(
                    onPressed: busy ? null : () => setState(() => step--),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      padding: EdgeInsets.zero,
                    ),
                    child: const Icon(Icons.arrow_back_rounded),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: _lime,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    onPressed: busy
                        ? null
                        : () {
                            const requiredFields = {
                              'brand',
                              'model',
                              'manufacturing_year',
                              'registration_year',
                              'registration_state',
                              'registration_number',
                              'km',
                              'fuel_type',
                              'transmission',
                              'price',
                              'seller_name',
                              'mobile',
                              'state',
                              'city',
                            };
                            final missing = _visibleFields
                                .where(
                                  (key) =>
                                      requiredFields.contains(key) &&
                                      values[key]!.text.trim().isEmpty,
                                )
                                .toList();
                            if (missing.isNotEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Please complete ' +
                                        missing.first.replaceAll('_', ' '),
                                  ),
                                ),
                              );
                            } else if (step == 2 && photos.length < 5) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Add at least 5 bike photos to continue.',
                                  ),
                                ),
                              );
                            } else if (step < 5) {
                              setState(() => step++);
                            } else {
                              _submit();
                            }
                          },
                    child: busy
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.black,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                step == 5 ? 'SUBMIT FOR REVIEW' : 'Continue',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Icon(
                                step == 5
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
