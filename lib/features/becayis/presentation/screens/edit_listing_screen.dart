import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/city_selector.dart';
import '../../domain/entities/becayis_ad.dart';
import '../providers/becayis_provider.dart';

/// İlan Düzenleme Ekranı.
///
/// Mevcut ilan verileriyle pre-populate edilir.
/// Kullanıcı alanları değiştirip kaydeder → PATCH /api/becayis/[id]
class EditListingScreen extends ConsumerStatefulWidget {
  const EditListingScreen({super.key, required this.ad});

  final BecayisAd ad;

  @override
  ConsumerState<EditListingScreen> createState() => _EditListingScreenState();
}

class _EditListingScreenState extends ConsumerState<EditListingScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleC;
  late final TextEditingController _branchC;
  late final TextEditingController _currentCityC;
  late final TextEditingController _currentDistrictC;
  late final TextEditingController _targetCityC;
  late final TextEditingController _descriptionC;

  String? _selectedRole;
  String? _selectedAssignment;
  bool _isSubmitting = false;

  // Tanımlı roller
  static const _knownRoles = {
    'isci': 'İşçi',
    'memur': 'Memur',
    'sozlesmeli': 'Sözleşmeli',
  };

  // Tanımlı atama yöntemleri
  static const _knownAssignments = {
    'becayis': 'Karşılıklı Becayiş',
    'nakil': 'Nakil / Tayin',
    'diger': 'Diğer',
  };

  List<DropdownMenuItem<String>> get _roleItems {
    final items = <DropdownMenuItem<String>>[];
    // Mevcut değer tanımlı değilse onu da ekle
    if (_selectedRole != null && !_knownRoles.containsKey(_selectedRole)) {
      items.add(
        DropdownMenuItem(value: _selectedRole, child: Text(_selectedRole!)),
      );
    }
    items.addAll(
      _knownRoles.entries.map(
        (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
      ),
    );
    return items;
  }

  List<DropdownMenuItem<String>> get _assignmentItems {
    final items = <DropdownMenuItem<String>>[];
    if (_selectedAssignment != null &&
        !_knownAssignments.containsKey(_selectedAssignment)) {
      items.add(
        DropdownMenuItem(
          value: _selectedAssignment,
          child: Text(_selectedAssignment!),
        ),
      );
    }
    items.addAll(
      _knownAssignments.entries.map(
        (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
      ),
    );
    return items;
  }

  @override
  void initState() {
    super.initState();
    final ad = widget.ad;

    _titleC = TextEditingController(text: ad.title);
    _branchC = TextEditingController(text: ad.branch ?? '');
    _currentCityC = TextEditingController(text: ad.currentCity);
    _currentDistrictC = TextEditingController(text: ad.currentDistrict ?? '');
    _targetCityC = TextEditingController(text: ad.targetCity);
    _descriptionC = TextEditingController(text: ad.description ?? '');
    _selectedRole = ad.role;
    _selectedAssignment = ad.assignmentMethod;
  }

  @override
  void dispose() {
    _titleC.dispose();
    _branchC.dispose();
    _currentCityC.dispose();
    _currentDistrictC.dispose();
    _targetCityC.dispose();
    _descriptionC.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final data = <String, dynamic>{};
    final ad = widget.ad;

    // Sadece değişenleri gönder
    void addIfChanged(String key, String? newVal, String? oldVal) {
      final nv = newVal?.trim();
      if (nv != null && nv.isNotEmpty && nv != (oldVal ?? '').trim()) {
        data[key] = nv;
      }
    }

    addIfChanged('title', _titleC.text, ad.title);
    addIfChanged('branch', _branchC.text, ad.branch);
    addIfChanged('currentCity', _currentCityC.text, ad.currentCity);
    addIfChanged('currentDistrict', _currentDistrictC.text, ad.currentDistrict);
    addIfChanged('targetCity', _targetCityC.text, ad.targetCity);
    addIfChanged('description', _descriptionC.text, ad.description);

    if (_selectedRole != ad.role) data['role'] = _selectedRole;
    if (_selectedAssignment != ad.assignmentMethod) {
      data['assignmentMethod'] = _selectedAssignment;
    }

    if (data.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Değişiklik yapılmadı.'),
            backgroundColor: AppColors.textHint,
          ),
        );
        setState(() => _isSubmitting = false);
      }
      return;
    }

    final ok = await ref.read(becayisProvider.notifier).updateAd(ad.id, data);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Düzenleme talebiniz admin onayına gönderildi!'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 3),
        ),
      );
      context.pop(true);
    } else {
      final err = ref.read(becayisProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(err ?? 'Güncelleme sırasında hata oluştu.'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'İlanı Düzenle',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Bekleyen Düzenleme Uyarısı ────────────
              if (widget.ad.status == 'pending_edit')
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.orange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        color: Colors.orange,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Bu ilan için zaten bir düzenleme talebi '
                          'admin onayında. Onayı bekleyin.',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Başlık ──────────────────────────────────
              _label('İlan Başlığı *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleC,
                decoration: _inputDeco('Başlık', Icons.title_rounded),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Başlık zorunludur' : null,
              ),
              const SizedBox(height: 16),

              // ── Personel Tipi ──────────────────────────
              _label('Personel Tipi'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: _inputDeco('Personel', Icons.badge_rounded),
                items: _roleItems,
                onChanged: (v) => setState(() => _selectedRole = v),
              ),
              const SizedBox(height: 16),

              // ── Branş ──────────────────────────────────
              _label('Branş / Unvan *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _branchC,
                decoration: _inputDeco('Örn: Hemşire', Icons.work_rounded),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Branş zorunludur' : null,
              ),
              const SizedBox(height: 16),

              // ── Mevcut Şehir + İlçe ──────────────────
              _label('Mevcut Şehir / İlçe (Görev Yerin) *'),
              const SizedBox(height: 6),
              CitySelector(
                initialCity: _currentCityC.text.isNotEmpty
                    ? _currentCityC.text
                    : null,
                initialDistrict: _currentDistrictC.text.isNotEmpty
                    ? _currentDistrictC.text
                    : null,
                isRequired: true,
                cityLabel: 'Mevcut Şehir',
                districtLabel: 'Mevcut İlçe',
                onCityChanged: (c) => _currentCityC.text = c ?? '',
                onDistrictChanged: (d) => _currentDistrictC.text = d ?? '',
              ),
              const SizedBox(height: 16),

              // ── Hedef Şehir ──────────────────────────
              _label('Hedef Şehir (Gitmek İstediğin) *'),
              const SizedBox(height: 6),
              CitySelector(
                initialCity: _targetCityC.text.isNotEmpty
                    ? _targetCityC.text
                    : null,
                showDistrict: false,
                isRequired: true,
                cityLabel: 'Hedef Şehir',
                onCityChanged: (c) => _targetCityC.text = c ?? '',
              ),
              const SizedBox(height: 16),

              // ── Atama Şekli ──────────────────────────
              _label('Atama Şekli'),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedAssignment,
                decoration: _inputDeco(
                  'Seçiniz',
                  Icons.swap_horizontal_circle_outlined,
                ),
                items: _assignmentItems,
                onChanged: (v) => setState(() => _selectedAssignment = v),
              ),
              const SizedBox(height: 16),

              // ── Açıklama ──────────────────────────────
              _label('Açıklama'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descriptionC,
                maxLines: 4,
                decoration: _inputDeco('Detaylı açıklama...', Icons.notes),
              ),
              const SizedBox(height: 32),

              // ── Kaydet ────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _isSubmitting ? 'Kaydediliyor...' : 'Değişiklikleri Kaydet',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.3,
      ),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(hintText: hint, prefixIcon: Icon(icon, size: 20));
  }
}
