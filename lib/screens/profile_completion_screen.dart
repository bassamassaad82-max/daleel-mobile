import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart' as pkg_provider;
import '../auth_state.dart';
import '../services/api_service.dart';

/// "Complete your profile" - optional extended info any logged-in user (any
/// role) can fill in any time after registering: full address, map location,
/// identity/passport documents, and any number of certificates. Mirrors the
/// web's Views/Profile/Complete.cshtml + ProfileController.
class ProfileCompletionScreen extends StatefulWidget {
  const ProfileCompletionScreen({super.key});

  @override
  State<ProfileCompletionScreen> createState() => _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _areaController = TextEditingController();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _certTitleController = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _locating = false;
  String? _error;
  String? _locationStatus;
  String? _identityDocumentUrl;
  String? _passportDocumentUrl;
  List<dynamic> _certificates = [];

  ApiService get _api => pkg_provider.Provider.of<AuthState>(context, listen: false).api;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _api.getProfileExtra();
      _addressController.text = data['fullAddress'] ?? '';
      _cityController.text = data['city'] ?? '';
      _areaController.text = data['area'] ?? '';
      _latController.text = data['latitude']?.toString() ?? '';
      _lngController.text = data['longitude']?.toString() ?? '';
      _identityDocumentUrl = data['identityDocumentUrl'];
      _passportDocumentUrl = data['passportDocumentUrl'];
      _certificates = data['certificates'] ?? [];
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Could not load your profile. Please try again.\nتعذر تحميل ملفك الشخصي. يرجى المحاولة مرة أخرى.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Same "use my location" pattern as register_screen.dart - fills lat/lng
  /// from the GPS, then reverse-geocodes into City/Area too, going further
  /// than the web version (its useMyLocation in site.js only fills lat/lng,
  /// since browsers can't reverse-geocode without a paid API).
  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _locationStatus = 'Locating... / جارٍ تحديد الموقع...';
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() => _locationStatus =
            'Location permission denied. Please allow location access.\nتم رفض إذن الموقع. يرجى السماح بالوصول إلى الموقع.');
        return;
      }

      if (!await Geolocator.isLocationServiceEnabled()) {
        setState(() => _locationStatus =
            'Location services are off. Please enable them.\nخدمات الموقع متوقفة. يرجى تفعيلها.');
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      _latController.text = position.latitude.toString();
      _lngController.text = position.longitude.toString();

      try {
        final placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final city = p.locality?.isNotEmpty == true ? p.locality! : (p.administrativeArea ?? '');
          final area = p.subLocality?.isNotEmpty == true ? p.subLocality! : (p.subAdministrativeArea ?? '');
          if (city.isNotEmpty) _cityController.text = city;
          if (area.isNotEmpty) _areaController.text = area;
        }
      } catch (_) {
        // Reverse geocoding can fail (no network, no geocoder on device) -
        // lat/lng are still set above, so this isn't fatal.
      }

      setState(() => _locationStatus =
          'Location set (${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}) / تم تحديد الموقع');
    } catch (e) {
      setState(() => _locationStatus =
          'Could not get your location. Please allow location access.\nتعذر تحديد موقعك. يرجى السماح بالوصول إلى الموقع.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _api.updateProfileExtra(
        fullAddress: _addressController.text.trim(),
        city: _cityController.text.trim(),
        area: _areaController.text.trim(),
        latitude: double.tryParse(_latController.text),
        longitude: double.tryParse(_lngController.text),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated. / تم تحديث الملف الشخصي.')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Could not save. Please try again. / تعذر الحفظ. يرجى المحاولة مرة أخرى.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickAndUpload(Future<Map<String, dynamic>> Function(String path) upload, void Function(Map<String, dynamic>) onDone) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked == null) return;
    setState(() => _saving = true);
    try {
      final result = await upload(picked.path);
      onDone(result);
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Upload failed. Please try again. / فشل الرفع. يرجى المحاولة مرة أخرى.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addCertificate() async {
    final title = _certTitleController.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please enter a title first. / يرجى إدخال العنوان أولاً.')));
      return;
    }
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
    if (picked == null) return;
    setState(() => _saving = true);
    try {
      final result = await _api.addCertificate(title, picked.path);
      setState(() {
        _certificates = result['certificates'] ?? [];
        _certTitleController.clear();
      });
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Upload failed. Please try again. / فشل الرفع. يرجى المحاولة مرة أخرى.')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteCertificate(int id) async {
    setState(() => _saving = true);
    try {
      final result = await _api.deleteCertificate(id);
      setState(() => _certificates = result['certificates'] ?? []);
    } catch (_) {
      // best-effort; leave list as-is on failure
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Complete your profile / إكمال الملف الشخصي')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        "None of this is required - it's all optional, and you can come back and finish it later.\n"
                        "كل هذا اختياري ولا يلزم لاستخدام 7ajtak - يمكنك العودة وإكماله لاحقاً.",
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      const Text('Address / العنوان', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      TextField(controller: _addressController, decoration: const InputDecoration(labelText: 'Full address / العنوان الكامل', border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      TextField(controller: _cityController, decoration: const InputDecoration(labelText: 'City / المدينة', border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      TextField(controller: _areaController, decoration: const InputDecoration(labelText: 'Area / neighborhood — المنطقة / الحي', border: OutlineInputBorder())),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _locating ? null : _useMyLocation,
                        icon: _locating
                            ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Icon(Icons.my_location),
                        label: const Text('Use my current location / استخدام موقعي الحالي'),
                      ),
                      if (_locationStatus != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(_locationStatus!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ),
                      const SizedBox(height: 12),
                      Row(children: [
                        Expanded(child: TextField(controller: _latController, decoration: const InputDecoration(labelText: 'Latitude / خط العرض', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                        const SizedBox(width: 8),
                        Expanded(child: TextField(controller: _lngController, decoration: const InputDecoration(labelText: 'Longitude / خط الطول', border: OutlineInputBorder()), keyboardType: TextInputType.number)),
                      ]),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _saving ? null : _save,
                        child: _saving ? const CircularProgressIndicator() : const Text('Save address / حفظ العنوان'),
                      ),
                      const Divider(height: 40),
                      const Text('Identity verification / التحقق من الهوية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('National ID / identity document — الهوية الوطنية'),
                        subtitle: Text(_identityDocumentUrl != null ? 'Uploaded / تم الرفع' : 'Not uploaded yet / لم يتم الرفع بعد'),
                        trailing: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => _pickAndUpload(_api.uploadIdentityDocument, (r) => setState(() => _identityDocumentUrl = r['identityDocumentUrl'])),
                          child: const Text('Upload / رفع'),
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Passport (optional) / جواز السفر (اختياري)'),
                        subtitle: Text(_passportDocumentUrl != null ? 'Uploaded / تم الرفع' : 'Not uploaded yet / لم يتم الرفع بعد'),
                        trailing: OutlinedButton(
                          onPressed: _saving
                              ? null
                              : () => _pickAndUpload(_api.uploadPassportDocument, (r) => setState(() => _passportDocumentUrl = r['passportDocumentUrl'])),
                          child: const Text('Upload / رفع'),
                        ),
                      ),
                      const Divider(height: 40),
                      const Text('Certificates & licenses / الشهادات والتراخيص', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 8),
                      ..._certificates.map((c) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(c['title'] ?? ''),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: _saving ? null : () => _deleteCertificate(c['id']),
                            ),
                          )),
                      if (_certificates.isEmpty)
                        const Text('No certificates added yet. / لم تتم إضافة أي شهادات بعد.', style: TextStyle(color: Colors.grey)),
                      const SizedBox(height: 12),
                      TextField(controller: _certTitleController, decoration: const InputDecoration(labelText: 'Certificate title / عنوان الشهادة', border: OutlineInputBorder())),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _saving ? null : _addCertificate,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Add certificate / إضافة شهادة'),
                      ),
                    ],
                  ),
                ),
    );
  }
}
