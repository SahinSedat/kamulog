import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/work_info_data.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/city_selector.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/datasources/becayis_remote_datasource.dart';
import '../providers/becayis_provider.dart';

/// Kamulog V2 — Yeni Becayiş İlanı Oluşturma Ekranı.
///
/// Kullanıcı profil bilgilerinden otomatik doldurulur.
/// İlan `pending` statüsüyle kaydedilir ve admin onayına gider.
class CreateListingScreen extends ConsumerStatefulWidget {
  const CreateListingScreen({super.key});

  @override
  ConsumerState<CreateListingScreen> createState() =>
      _CreateListingScreenState();
}

class _CreateListingScreenState extends ConsumerState<CreateListingScreen> {
  final _formKey = GlobalKey<FormState>();

  // Form kontrolcüleri
  final _titleController = TextEditingController();
  final _branchController = TextEditingController();
  final _currentCityController = TextEditingController();
  final _currentDistrictController = TextEditingController();
  final _targetCityController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedRole = 'isci';
  String? _selectedAssignment;
  String? _selectedInstitutionId;
  bool _isSubmitting = false;

  // Kurum listesi
  List<Map<String, dynamic>> _institutions = [];

  @override
  void initState() {
    super.initState();
    _prefillFromProfile();
    _loadInstitutions();
    // İlan maliyetini ve rol sayılarını yükle
    Future.microtask(() {
      ref.read(becayisProvider.notifier).loadAds();
      // Profil tamamlanma kontrolü
      _checkProfileCompleteness();
    });
  }

  /// Profil bilgilerinden otomatik doldurma.
  void _prefillFromProfile() {
    final user = ref.read(authProvider).currentUser;
    if (user == null) return;

    // Şehir ve ilçe
    if (user.city != null) _currentCityController.text = user.city!;
    if (user.district != null) _currentDistrictController.text = user.district!;

    // Branş — önce unvan, yoksa title alanından
    if (user.unvan != null && user.unvan!.isNotEmpty) {
      _branchController.text = user.unvan!;
    } else if (user.title != null) {
      _branchController.text = user.title!;
    }

    // Atama yöntemi — profildeki atamaYontemi
    if (user.atamaYontemi != null) {
      _selectedAssignment = user.atamaYontemi;
    }

    // Kadro türü — istihdamTuru veya employmentType'dan türet
    if (user.istihdamTuru != null) {
      final it = user.istihdamTuru!.toLowerCase();
      if (it.contains('4/d') || it.contains('işçi') || it.contains('isci')) {
        _selectedRole = 'isci';
      } else if (it.contains('4/a') || it.contains('memur')) {
        _selectedRole = 'memur';
      } else if (it.contains('4/b') ||
          it.contains('sözleşmeli') ||
          it.contains('sozlesmeli')) {
        _selectedRole = 'sozlesmeli';
      }
    } else if (user.employmentType != null) {
      final et = user.employmentType!.toLowerCase();
      if (et.contains('isci') || et.contains('işçi')) {
        _selectedRole = 'isci';
      } else if (et.contains('memur')) {
        _selectedRole = 'memur';
      } else if (et.contains('sozlesmeli') || et.contains('sözleşmeli')) {
        _selectedRole = 'sozlesmeli';
      }
    }
  }

  /// Kurum listesini yükle.
  Future<void> _loadInstitutions() async {
    try {
      final datasource = ref.read(becayisRemoteDataSourceProvider);
      final list = await datasource.getInstitutions();
      if (mounted) {
        setState(() => _institutions = list);

        // Profildeki kurum ismini eşleştirerek seç
        final user = ref.read(authProvider).currentUser;
        if (user?.institutionName != null) {
          for (final inst in list) {
            if (inst['name'].toString().toLowerCase().contains(
                  user!.institutionName!.toLowerCase(),
                ) ||
                user.institutionName!.toLowerCase().contains(
                  inst['name'].toString().toLowerCase(),
                )) {
              setState(() => _selectedInstitutionId = inst['id'] as String);
              break;
            }
          }
        }
      }
    } catch (_) {}
  }

  /// Profil bilgileri tamamlanmamışsa uyarı göster.
  void _checkProfileCompleteness() {
    final user = ref.read(authProvider).currentUser;
    if (user == null) return;

    final missing = <String>[];
    // İletişim (zorunlu)
    if (user.firstName == null || user.firstName!.isEmpty) {
      missing.add('Ad');
    }
    if (user.lastName == null || user.lastName!.isEmpty) {
      missing.add('Soyad');
    }
    // Kişisel (zorunlu)
    if (user.city == null || user.city!.isEmpty) {
      missing.add('Şehir');
    }
    // Çalışma Bilgileri (zorunlu)
    if (user.employmentType == null || user.employmentType!.isEmpty) {
      missing.add('Çalışma Türü');
    }
    if (user.hizmetSinifi == null || user.hizmetSinifi!.isEmpty) {
      missing.add('Hizmet Sınıfı');
    }
    if (user.unvan == null || user.unvan!.isEmpty) {
      missing.add('Ünvan (Kadro)');
    }
    if (user.atamaYontemi == null || user.atamaYontemi!.isEmpty) {
      missing.add('Atama Yöntemi');
    }

    if (missing.isEmpty) return;

    // Profil eksik — dialog göster
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
              SizedBox(width: 8),
              Text('Profil Eksik'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'İlan verebilmek için aşağıdaki bilgilerinizi tamamlamanız gerekiyor:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              ...missing.map(
                (m) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(Icons.circle, size: 6, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text(
                        m,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.pop(); // İlan sayfasından çık
              },
              child: const Text('Geri Dön'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('Profili Düzenle'),
              onPressed: () {
                Navigator.pop(ctx);
                context.pop(); // İlan sayfasından çık
                context.push('/profile/edit'); // Profil düzenlemeye git
              },
            ),
          ],
        ),
      );
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _branchController.dispose();
    _currentCityController.dispose();
    _currentDistrictController.dispose();
    _targetCityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).currentUser;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Yeni İlan Ver',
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
              // ── Bilgi Kartı ─────────────────────────
              _buildInfoCard(user, theme),
              const SizedBox(height: 20),

              // ── İlan Başlığı ────────────────────────
              _sectionLabel('İlan Başlığı *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _titleController,
                decoration: _inputDecoration(
                  'Örn: İstanbul Sağlık Bakanlığı - Ankara Becayiş',
                  Icons.title_rounded,
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Başlık zorunludur' : null,
              ),
              const SizedBox(height: 16),

              // ── Kadro Türü ──────────────────────────
              _sectionLabel('Kadro Türü *'),
              const SizedBox(height: 6),
              _buildRoleSelector(),
              const SizedBox(height: 16),

              // ── Kurum ───────────────────────────────
              _sectionLabel('Kurum'),
              const SizedBox(height: 6),
              _buildInstitutionDropdown(),
              const SizedBox(height: 16),

              // ── Branş / Unvan ───────────────────────
              _sectionLabel('Branş / Unvan *'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _branchController,
                decoration: _inputDecoration(
                  'Örn: 696 KHK Veri Giriş, Hemşire...',
                  Icons.badge_rounded,
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Branş zorunludur' : null,
              ),
              const SizedBox(height: 16),

              // ── Mevcut Şehir + İlçe ──────────────────
              _sectionLabel('Mevcut Şehir / İlçe (Görev Yerin) *'),
              const SizedBox(height: 6),
              CitySelector(
                initialCity: _currentCityController.text.isNotEmpty
                    ? _currentCityController.text
                    : null,
                initialDistrict: _currentDistrictController.text.isNotEmpty
                    ? _currentDistrictController.text
                    : null,
                isRequired: true,
                cityLabel: 'Mevcut Şehir',
                districtLabel: 'Mevcut İlçe',
                onCityChanged: (city) {
                  _currentCityController.text = city ?? '';
                },
                onDistrictChanged: (district) {
                  _currentDistrictController.text = district ?? '';
                },
              ),
              const SizedBox(height: 16),

              // ── Hedef Şehir ─────────────────────────
              _sectionLabel('Hedef Şehir (Gitmek İstediğin) *'),
              const SizedBox(height: 6),
              CitySelector(
                initialCity: _targetCityController.text.isNotEmpty
                    ? _targetCityController.text
                    : null,
                showDistrict: false,
                isRequired: true,
                cityLabel: 'Hedef Şehir',
                onCityChanged: (city) {
                  _targetCityController.text = city ?? '';
                },
              ),
              const SizedBox(height: 16),

              // ── Atama Yöntemi ───────────────────────
              _sectionLabel('Atama Yöntemi'),
              const SizedBox(height: 6),
              _buildAssignmentDropdown(),
              const SizedBox(height: 16),

              // ── Açıklama ───────────────────────────
              _sectionLabel('Açıklama'),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: _inputDecoration(
                  'İlanınız hakkında detaylı bilgi yazabilirsiniz...',
                  Icons.description_rounded,
                ),
              ),
              const SizedBox(height: 24),

              // ── Jeton Maliyeti ──────────────────────
              _buildCostCard(
                user,
                theme,
                ref.watch(becayisProvider).listingCost,
              ),
              const SizedBox(height: 16),

              // ── Gönder Butonu ───────────────────────
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _isSubmitting ? 'Gönderiliyor...' : 'İlanı Onaya Gönder',
                  ),
                  onPressed: _isSubmitting ? null : _submitListing,
                ),
              ),
              const SizedBox(height: 12),

              // ── Uyarı ──────────────────────────────
              Text(
                '⚠️ İlanınız admin onayından geçtikten sonra yayınlanacaktır.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textHint,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  // ── Bilgi Kartı ────────────────────────────────────────────

  Widget _buildInfoCard(dynamic user, ThemeData theme) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.info, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profilinizden otomatik dolduruldu',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.info,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Bilgilerinizi kontrol edin ve eksik alanları doldurun.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textHint,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Kadro Seçici ───────────────────────────────────────────

  Widget _buildRoleSelector() {
    return Row(
      children: [
        _roleOption('İşçi', 'isci', Icons.engineering_rounded),
        const SizedBox(width: 8),
        _roleOption('Memur', 'memur', Icons.account_balance_rounded),
        const SizedBox(width: 8),
        _roleOption('Sözleşmeli', 'sozlesmeli', Icons.badge_rounded),
      ],
    );
  }

  Widget _roleOption(String label, String value, IconData icon) {
    final isActive = _selectedRole == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedRole = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.secondary.withValues(alpha: 0.1)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isActive ? AppColors.secondary : AppColors.border,
              width: isActive ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 20,
                color: isActive ? AppColors.secondary : AppColors.textHint,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive
                      ? AppColors.secondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Kurum Seçici ──────────────────────────────────────────

  Widget _buildInstitutionDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedInstitutionId,
      isExpanded: true,
      decoration: _inputDecoration('Kurum seçin', Icons.business_rounded),
      items: [
        const DropdownMenuItem(value: null, child: Text('Seçilmedi')),
        ..._institutions.map(
          (inst) => DropdownMenuItem(
            value: inst['id'] as String,
            child: Text(
              inst['name'] as String,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (val) => setState(() => _selectedInstitutionId = val),
    );
  }

  // ── Atama Yöntemi ─────────────────────────────────────────

  Widget _buildAssignmentDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: _selectedAssignment,
      isExpanded: true,
      decoration: _inputDecoration(
        'Atama yöntemi seçin',
        Icons.assignment_rounded,
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('Seçilmedi')),
        ...WorkInfoData.atamaYontemleri.map(
          (m) => DropdownMenuItem(value: m, child: Text(m)),
        ),
      ],
      onChanged: (val) => setState(() => _selectedAssignment = val),
    );
  }

  // ── Jeton Maliyet Kartı ───────────────────────────────────

  Widget _buildCostCard(dynamic user, ThemeData theme, int listingCost) {
    final credits = user?.credits ?? 0;
    final hasEnough = credits >= listingCost;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: hasEnough
            ? AppColors.success.withValues(alpha: 0.06)
            : AppColors.error.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: hasEnough
              ? AppColors.success.withValues(alpha: 0.2)
              : AppColors.error.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.monetization_on_rounded,
            color: hasEnough ? AppColors.success : AppColors.error,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'İlan Ücreti: $listingCost Jeton',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: hasEnough ? AppColors.success : AppColors.error,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Mevcut bakiyeniz: $credits Jeton',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
                if (!hasEnough) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Yeterli jetonunuz bulunmamaktadır.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Gönder ─────────────────────────────────────────────────

  Future<void> _submitListing() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    final ok = await ref
        .read(becayisProvider.notifier)
        .createAd(
          title: _titleController.text.trim(),
          branch: _branchController.text.trim(),
          currentCity: _currentCityController.text.trim(),
          targetCity: _targetCityController.text.trim(),
          role: _selectedRole,
          institutionId: _selectedInstitutionId,
          currentDistrict: _currentDistrictController.text.trim().isNotEmpty
              ? _currentDistrictController.text.trim()
              : null,
          assignmentMethod: _selectedAssignment,
          description: _descriptionController.text.trim(),
        );

    if (!mounted) return;

    setState(() => _isSubmitting = false);

    if (ok) {
      // Dialog ile bildirim — SnackBar pop() ile kayboluyordu
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          icon: const Icon(
            Icons.check_circle,
            color: AppColors.success,
            size: 48,
          ),
          title: const Text('İlan Gönderildi!'),
          content: const Text(
            'İlanınız başarıyla oluşturuldu ve admin onayına gönderildi.\n\n'
            'Onaylandıktan sonra ilanınız yayınlanacaktır.',
            textAlign: TextAlign.center,
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      );
      if (mounted) context.pop();
    } else {
      final error = ref.read(becayisProvider).error;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'İlan oluşturulurken bir hata oluştu.'),
          backgroundColor: AppColors.error,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ── Yardımcılar ────────────────────────────────────────────

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: AppColors.textHint, fontSize: 14),
      prefixIcon: Icon(icon, size: 20, color: AppColors.secondary),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.secondary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    );
  }
}
