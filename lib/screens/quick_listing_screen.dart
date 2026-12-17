import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart' as pkg_provider;
import 'package:shared_preferences/shared_preferences.dart';
import '../auth_state.dart';
import '../listing_kind.dart';
import '../models/models.dart';
import '../phone_utils.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

const Color _brand = Color(0xFF0F766E);
const int _maxPhotos = 10;

// (value the API expects, Arabic label)
const _deals = {'ForSale': 'للبيع', 'ForRent': 'للإيجار'};
const _propertyKinds = {
  'Apartment': 'شقة', 'House': 'بيت', 'Land': 'أرض', 'Office': 'مكتب', 'Shop': 'محل', 'Warehouse': 'مستودع', 'Chalet': 'شاليه',
};
const _stayTypes = {'Apartment': 'شقة', 'Room': 'غرفة', 'House': 'بيت', 'Studio': 'ستوديو', 'Villa': 'فيلا'};
const _gears = {'Automatic': 'أوتوماتيك', 'Manual': 'عادي'};
const _fuels = {'Petrol': 'بنزين', 'Diesel': 'مازوت', 'Hybrid': 'هايبرد', 'Electric': 'كهرباء'};
const _conditions = {'New': 'جديد', 'Used': 'مستعمل'};

/// One short form per listing type - the app twin of the website's JoinController.
/// Only what a buyer needs to call; details are added later from "My listings".
/// The matching role is added automatically on save, so nobody has to "get a role" first.
class QuickListingScreen extends StatefulWidget {
  final ListingKind kind;
  const QuickListingScreen({super.key, required this.kind});

  @override
  State<QuickListingScreen> createState() => _QuickListingScreenState();
}

class _QuickListingScreenState extends State<QuickListingScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _area = TextEditingController();
  final _price = TextEditingController();
  final _phone = TextEditingController();
  final _description = TextEditingController();
  final _office = TextEditingController();
  final _year = TextEditingController();
  final _mileage = TextEditingController();
  final _guests = TextEditingController();

  bool _isOffice = false;
  String _deal = 'ForSale';
  String _propertyKind = 'Apartment';
  String _stayType = 'Apartment';
  String _gear = 'Automatic';
  String _fuel = 'Petrol';
  String _condition = 'Used';

  List<CarBrand> _brands = [];
  int? _brandId;
  int? _modelId;
  List<MarketplaceCategory> _categories = [];
  int? _subCategoryId;

  List<XFile> _photos = [];
  bool _needsPhone = false;
  bool _saving = false;
  String? _error;

  ListingKind get _kind => widget.kind;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prepare());
  }

  @override
  void dispose() {
    for (final c in [_title, _description, _area, _price, _phone, _office, _year, _mileage, _guests]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _prepare() async {
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    if (_kind == ListingKind.property) {
      // An office adding its 2nd, 3rd... property shouldn't retype its name.
      final office = (await SharedPreferences.getInstance()).getString('officeName');
      if (mounted && office != null) {
        setState(() {
          _isOffice = true;
          _office.text = office;
        });
      }
    }
    await _loadChoices(auth);

    // People who logged in before this version have no phone saved on the device.
    if ((auth.phone ?? '').isEmpty) {
      try {
        await auth.setPhone(await auth.api.accountPhone());
      } catch (_) {
        // Offline: the form then simply asks for the number.
      }
    }
    if (mounted) setState(() => _needsPhone = (auth.phone ?? '').isEmpty);
  }

  Future<void> _loadChoices(AuthState auth) async {
    if (_kind != ListingKind.car && _kind != ListingKind.item) return;
    try {
      if (_kind == ListingKind.car) {
        final brands = await auth.api.carBrands();
        if (mounted) setState(() => _brands = brands);
      } else {
        final categories = await auth.api.marketplaceCategories();
        if (mounted) setState(() => _categories = categories);
      }
      if (mounted) setState(() => _error = null);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر تحميل القائمة. تأكد من الإنترنت واضغط «إعادة المحاولة».');
    }
  }

  bool get _choicesMissing =>
      (_kind == ListingKind.car && _brands.isEmpty) || (_kind == ListingKind.item && _categories.isEmpty);

  Future<void> _pickPhotos() async {
    final picked = await ImagePicker().pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked.isEmpty || !mounted) return;
    setState(() => _photos = [..._photos, ...picked].take(_maxPhotos).toList());
  }

  Future<void> _ensureRole(AuthState auth) async {
    if (_kind.isMine(auth)) return;
    final response = switch (_kind) {
      ListingKind.property => await auth.api.addAgentRole(),
      ListingKind.stay => await auth.api.addHostRole(),
      _ => await auth.api.addSellerRole(),
    };
    await auth.setFromAuthResponse(response);
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final auth = pkg_provider.Provider.of<AuthState>(context, listen: false);
    final navigator = Navigator.of(context);
    try {
      if (_needsPhone) {
        await auth.setPhone(await auth.api.setAccountPhone(toLatinDigits(_phone.text).trim()));
        if (mounted) setState(() => _needsPhone = false);
      }
      await _ensureRole(auth);
      final saved = await _create(auth);

      // The listing exists now: a failed photo must not lose it or create it twice.
      var failed = 0;
      for (var i = 0; i < _photos.length; i++) {
        try {
          await _uploadPhoto(auth.api, saved.id, _photos[i].path, cover: i - failed == 0);
        } catch (_) {
          failed++;
        }
      }

      navigator.pushReplacement<void, bool>(
        MaterialPageRoute(
          builder: (_) => ListingDoneScreen(kind: _kind, title: saved.title, isLive: saved.isLive, failedPhotos: failed),
        ),
        result: true, // tells "My listings" to refresh
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذر الوصول إلى الخادم. يرجى المحاولة مرة أخرى.\nCould not reach the server. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<({int id, String title, bool isLive})> _create(AuthState auth) async {
    final area = _area.text.trim();
    final price = parsePrice(_price.text) ?? 0;
    final phone = auth.phone;

    switch (_kind) {
      case ListingKind.property:
        final office = _isOffice ? _office.text.trim() : '';
        final prefs = await SharedPreferences.getInstance();
        if (office.isEmpty) {
          await prefs.remove('officeName');
        } else {
          await prefs.setString('officeName', office);
        }
        final p = await auth.api.createPropertyListing(PropertyListingItem(
          id: 0,
          listingType: _deal,
          kind: _propertyKind,
          title: '$_propertyKind ${_deal == 'ForRent' ? 'for rent' : 'for sale'} - $area',
          titleAr: '${_propertyKinds[_propertyKind]} ${_deals[_deal]} - $area',
          description: office.isEmpty ? null : 'المكتب العقاري: $office',
          priceUsd: price,
          bedrooms: 0,
          bathrooms: 0,
          area: area,
          contactPhone: phone,
          contactWhatsApp: phone,
          isApproved: false,
          isPublished: true,
          isSold: false,
          agentName: '',
        ));
        return (id: p.id, title: p.titleAr ?? p.title, isLive: p.isApproved);

      case ListingKind.stay:
        final r = await auth.api.createRentalListing(HostRentalListingItem(
          id: 0,
          title: '$_stayType for short stays - $area',
          titleAr: '${_stayTypes[_stayType]} لإقامة قصيرة - $area',
          description: '',
          propertyType: _stayType,
          area: area,
          latitude: 34.4367, // Tripoli centre; the exact pin is optional and set when editing
          longitude: 35.8497,
          pricePerNightUsd: price,
          maxGuests: parseWholeNumber(_guests.text)!,
          bedrooms: 0,
          bathrooms: 0,
          isApproved: false,
          isPublished: true,
          createdAtUtc: DateTime.now(),
        ));
        return (id: r.id, title: r.titleAr ?? r.title, isLive: r.isApproved);

      case ListingKind.car:
        final c = await auth.api.createCarListing(CarListingItem(
          id: 0,
          carBrandId: _brandId!,
          brandName: '',
          carModelId: _modelId!,
          modelName: '',
          year: parseWholeNumber(_year.text)!,
          mileageKm: parseWholeNumber(_mileage.text) ?? 0,
          priceUsd: price,
          condition: 'Used',
          transmission: _gear,
          fuel: _fuel,
          area: area,
          contactPhone: phone,
          contactWhatsApp: phone,
          isApproved: false,
          isPublished: true,
          isSold: false,
          sellerName: '',
        ));
        return (id: c.id, title: '${c.brandName} ${c.modelName} ${c.year}', isLive: c.isApproved);

      case ListingKind.item:
        final category = _categories.firstWhere((c) => c.subCategories.any((s) => s.id == _subCategoryId));
        final m = await auth.api.createMarketplaceListing(MarketplaceListingItem(
          id: 0,
          marketplaceCategoryId: category.id,
          categoryName: '',
          marketplaceSubCategoryId: _subCategoryId!,
          subCategoryName: '',
          title: _title.text.trim(),
          description: _description.text.trim().isEmpty ? null : _description.text.trim(),
          condition: _condition,
          priceUsd: price,
          area: area,
          contactPhone: phone,
          contactWhatsApp: phone,
          isApproved: false,
          isPublished: true,
          isSold: false,
          sellerName: '',
        ));
        return (id: m.id, title: m.title, isLive: m.isApproved);

      case ListingKind.service:
        throw StateError('Services use AddProviderRoleScreen');
    }
  }

  /// First photo = cover, the rest = gallery.
  Future<void> _uploadPhoto(ApiService api, int id, String path, {required bool cover}) async {
    switch (_kind) {
      case ListingKind.property:
        cover ? await api.uploadPropertyCover(id, path) : await api.addPropertyGalleryPhoto(id, path);
      case ListingKind.stay:
        cover ? await api.uploadRentalCover(id, path) : await api.addRentalGalleryPhoto(id, path);
      case ListingKind.car:
        cover ? await api.uploadCarCover(id, path) : await api.addCarGalleryPhoto(id, path);
      case ListingKind.item:
        cover ? await api.uploadMarketplaceCover(id, path) : await api.addMarketplaceGalleryPhoto(id, path);
      case ListingKind.service:
        break;
    }
  }

  // ------------------------------------------------------------------- Widgets

  Widget _label(String text) =>
      Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)));

  Widget _field(String label, TextEditingController controller,
      {String? hint, TextInputType? keyboard, int maxLines = 1, String? Function(String)? check}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          TextFormField(
            controller: controller,
            keyboardType: keyboard,
            maxLines: maxLines,
            minLines: maxLines > 1 ? 3 : null,
            decoration: InputDecoration(hintText: hint, border: const OutlineInputBorder(), filled: true, fillColor: Colors.white),
            validator: check == null ? null : (v) => check((v ?? '').trim()),
          ),
        ],
      ),
    );
  }

  Widget _choices(String label, Map<String, String> options, String selected, ValueChanged<String> onPick) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final o in options.entries)
                ChoiceChip(
                  label: Text(o.value),
                  selected: o.key == selected,
                  onSelected: (_) => onPick(o.key),
                  showCheckmark: false,
                  selectedColor: _brand,
                  labelStyle: TextStyle(fontSize: 16, color: o.key == selected ? Colors.white : const Color(0xFF1E293B)),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdown(String label, int? value, List<DropdownMenuItem<int>> items, ValueChanged<int?> onChanged, String missing, {Key? key}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label),
          DropdownButtonFormField<int>(
            key: key,
            value: value,
            isExpanded: true,
            decoration: const InputDecoration(border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
            hint: const Text('اختر'),
            items: items,
            onChanged: onChanged,
            validator: (v) => v == null ? missing : null,
          ),
        ],
      ),
    );
  }

  String? _required(String v, String message) => v.isEmpty ? message : null;

  List<Widget> _kindFields() {
    switch (_kind) {
      case ListingKind.property:
        return [
          _choices('أنا', const {'office': 'مكتب عقاري', 'owner': 'المالك'}, _isOffice ? 'office' : 'owner',
              (v) => setState(() => _isOffice = v == 'office')),
          if (_isOffice) _field('اسم المكتب (اختياري)', _office),
          _choices('العقار', _deals, _deal, (v) => setState(() => _deal = v)),
          _choices('النوع', _propertyKinds, _propertyKind, (v) => setState(() => _propertyKind = v)),
        ];
      case ListingKind.stay:
        return [
          _choices('النوع', _stayTypes, _stayType, (v) => setState(() => _stayType = v)),
          _field('عدد الضيوف', _guests, keyboard: TextInputType.number, check: (v) {
            final n = parseWholeNumber(v);
            return n == null || n < 1 || n > 50 ? 'اكتب عدد الضيوف من 1 إلى 50' : null;
          }),
        ];
      case ListingKind.car:
        final models = _brands.where((b) => b.id == _brandId).expand((b) => b.models).toList();
        return [
          _dropdown('الماركة', _brandId, [for (final b in _brands) DropdownMenuItem(value: b.id, child: Text(b.name))], (v) {
            setState(() {
              _brandId = v;
              _modelId = null;
            });
          }, 'اختر الماركة'),
          _dropdown('الموديل', _modelId, [for (final m in models) DropdownMenuItem(value: m.id, child: Text(m.name))],
              (v) => setState(() => _modelId = v), 'اختر الموديل',
              key: ValueKey('models_$_brandId')),
          _field('سنة الصنع', _year, hint: '2015', keyboard: TextInputType.number, check: (v) {
            final n = parseWholeNumber(v);
            return n == null || n < 1950 || n > DateTime.now().year + 1 ? 'اكتب سنة الصنع' : null;
          }),
          _field('المسافة بالكيلومتر (اختياري)', _mileage, keyboard: TextInputType.number,
              check: (v) => v.isNotEmpty && parseWholeNumber(v) == null ? 'اكتب رقماً' : null),
          _choices('ناقل الحركة', _gears, _gear, (v) => setState(() => _gear = v)),
          _choices('الوقود', _fuels, _fuel, (v) => setState(() => _fuel = v)),
        ];
      case ListingKind.item:
        return [
          _field('العنوان', _title, hint: 'مثلاً: آلة قهوة، أو: مساحة دراسة', check: (v) => _required(v, 'اكتب العنوان')),
          _field('التفاصيل (اختياري: الوصف، الأسعار، العنوان)', _description, keyboard: TextInputType.multiline, maxLines: 6, check: (v) => null),
          _dropdown(
              'الفئة',
              _subCategoryId,
              [
                for (final c in _categories)
                  for (final s in c.subCategories)
                    DropdownMenuItem(
                      value: s.id,
                      child: Text('${c.nameAr.isEmpty ? c.name : c.nameAr} - ${s.nameAr.isEmpty ? s.name : s.nameAr}',
                          overflow: TextOverflow.ellipsis),
                    ),
              ],
              (v) => setState(() => _subCategoryId = v),
              'اختر الفئة'),
          _choices('الحالة', _conditions, _condition, (v) => setState(() => _condition = v)),
        ];
      case ListingKind.service:
        return const [];
    }
  }

  /// "Services & Offers" listings don't need a price (it may be per day / week / month and is on the picture).
  bool get _isServiceOffer =>
      _kind == ListingKind.item &&
      _categories.any((c) => c.name == 'Services & Offers' && c.subCategories.any((s) => s.id == _subCategoryId));

  String get _priceLabel => switch (_kind) {
        ListingKind.item when _isServiceOffer => 'السعر (اختياري - اكتبه في الصورة)',
        ListingKind.stay => 'سعر الليلة (\$)',
        ListingKind.property when _deal == 'ForRent' => 'الإيجار الشهري (\$)',
        _ => 'السعر (\$)',
      };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F9FB),
        appBar: AppBar(title: Text(_kind.stepAr)),
        body: SafeArea(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ..._kindFields(),
                  _field('المنطقة', _area, hint: 'مثلاً: الميناء', check: (v) => _required(v, 'اكتب المنطقة')),
                  _field(_priceLabel, _price, keyboard: const TextInputType.numberWithOptions(decimal: true), check: (v) {
                    if (_isServiceOffer && v.trim().isEmpty) return null;
                    final n = parsePrice(v);
                    return n == null || n < 1 || n > 99999999 ? 'اكتب السعر' : null;
                  }),
                  if (_needsPhone)
                    _field('رقم هاتفك (واتساب)', _phone, hint: '03 123 456', keyboard: TextInputType.phone,
                        check: (v) => whatsAppNumber(v).length < 10 ? 'اكتب رقم هاتفك ليتواصل معك الزبائن' : null),
                  OutlinedButton.icon(
                    onPressed: _photos.length >= _maxPhotos ? null : _pickPhotos,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(72),
                      backgroundColor: const Color(0xFFE6F2F0),
                      foregroundColor: const Color(0xFF0B5C56),
                      side: const BorderSide(color: _brand, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined, size: 26),
                    label: const Text('أضف صوراً من هاتفك'),
                  ),
                  if (_photos.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final photo in _photos) _thumb(photo)],
                      ),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Text(_error!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 15)),
                    ),
                  const SizedBox(height: 18),
                  if (_choicesMissing && _error != null)
                    OutlinedButton(
                      onPressed: () => _loadChoices(pkg_provider.Provider.of<AuthState>(context, listen: false)),
                      child: const Text('إعادة المحاولة'),
                    )
                  else
                    FilledButton(
                      onPressed: _saving ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _brand,
                        minimumSize: const Size.fromHeight(54),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      child: Text(_saving ? 'لحظة من فضلك...' : 'إرسال الإعلان'),
                    ),
                  const SizedBox(height: 10),
                  const Text('يمكنك إضافة تفاصيل أكثر لاحقاً',
                      textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF52606F), fontSize: 14)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _thumb(XFile photo) {
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(File(photo.path), width: 76, height: 76, fit: BoxFit.cover),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton.filled(
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            tooltip: 'حذف الصورة',
            onPressed: _saving ? null : () => setState(() => _photos = _photos.where((p) => p != photo).toList()),
            icon: const Icon(Icons.close),
          ),
        ),
      ],
    );
  }
}

/// "Your listing is live" + add another.
class ListingDoneScreen extends StatelessWidget {
  final ListingKind kind;
  final String title;
  final bool isLive;
  final int failedPhotos;
  const ListingDoneScreen({super.key, required this.kind, required this.title, required this.isLive, this.failedPhotos = 0});

  @override
  Widget build(BuildContext context) {
    void replace(Widget screen) => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => screen));
    const size = Size.fromHeight(54);
    const text = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: const Text('حاجتك')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const SizedBox(height: 24),
              const Center(child: Icon(Icons.check_circle, size: 96, color: _brand)),
              const SizedBox(height: 16),
              Text(isLive ? 'إعلانك منشور الآن!' : 'وصلنا إعلانك!',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(isLive ? 'يستطيع الزبائن رؤيته والاتصال بك.' : 'سيظهر للناس بعد مراجعة الإدارة.',
                  textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Color(0xFF52606F))),
              const SizedBox(height: 14),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              if (failedPhotos > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text('لم نتمكن من رفع $failedPhotos من الصور. يمكنك إضافتها من «كل إعلاناتي».',
                      textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFB42318))),
                ),
              const SizedBox(height: 28),
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: _brand, minimumSize: size, textStyle: text),
                onPressed: () => replace(QuickListingScreen(kind: kind)),
                icon: const Icon(Icons.add),
                label: const Text('أضف إعلاناً آخر'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: size, textStyle: text),
                onPressed: () => replace(kind.mineScreen()),
                child: const Text('كل إعلاناتي'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context)
                    .pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const HomeScreen()), (route) => false),
                child: const Text('الصفحة الرئيسية'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
