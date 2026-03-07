import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import '../../../../core/constants/work_info_data.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/city_selector.dart';
import '../../../../core/widgets/premium_avatar.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../becayis/data/datasources/becayis_remote_datasource.dart';
import '../providers/profile_provider.dart';

/// Kamulog V2 — Profil Düzenleme Ekranı.
///
/// Sunucu User modeliyle tam uyumlu alanları düzenler.
/// Email ve telefon kilitli (ayrı doğrulama gerektirir).
/// Avatar galeriden/kameradan seçilip crop edilir ve base64 olarak yüklenir.
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstNameC;
  late final TextEditingController _lastNameC;
  late final TextEditingController _cityC;
  late final TextEditingController _districtC;
  late final TextEditingController _addressC;
  late final TextEditingController _postalCodeC;
  late final TextEditingController _institutionC;
  late final TextEditingController _titleC;
  late final TextEditingController _tcKimlikC;
  late final TextEditingController _customUnvanC;

  String? _selectedEmploymentType;
  String? _selectedHizmetSinifi;
  String? _selectedUnvan;
  String? _selectedIstihdamTuru;
  String? _selectedAtamaYontemi;
  bool _isAriyor = false;
  bool _kvkkAccepted = false;
  bool _userAgreementAccepted = false;
  List<Map<String, dynamic>> _institutions = [];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).currentUser;

    _firstNameC = TextEditingController(text: user?.firstName ?? '');
    _lastNameC = TextEditingController(text: user?.lastName ?? '');
    _cityC = TextEditingController(text: user?.city ?? '');
    _districtC = TextEditingController(text: user?.district ?? '');
    _addressC = TextEditingController(text: user?.address ?? '');
    _postalCodeC = TextEditingController(text: user?.postalCode ?? '');
    _institutionC = TextEditingController(text: user?.institutionName ?? '');
    _titleC = TextEditingController(text: user?.title ?? '');
    _tcKimlikC = TextEditingController(text: user?.tcKimlik ?? '');
    _customUnvanC = TextEditingController();
    _selectedEmploymentType = user?.employmentType;
    _selectedHizmetSinifi = user?.hizmetSinifi;
    _selectedIstihdamTuru = user?.istihdamTuru;
    _selectedAtamaYontemi = user?.atamaYontemi;
    _isAriyor = user?.isAriyor ?? false;
    _kvkkAccepted = user?.kvkkAccepted ?? false;
    _userAgreementAccepted = user?.userAgreementAccepted ?? false;

    // Ünvan: eğer kayıtlı değer standart listede yoksa 'Diğer' olarak işaretle
    final storedUnvan = user?.unvan;
    if (storedUnvan != null && storedUnvan.isNotEmpty) {
      final allUnvan = _selectedHizmetSinifi != null
          ? WorkInfoData.getUnvanlar(_selectedHizmetSinifi!)
          : WorkInfoData.tumUnvanlar;
      if (allUnvan.contains(storedUnvan)) {
        _selectedUnvan = storedUnvan;
      } else {
        _selectedUnvan = 'Diğer';
        _customUnvanC.text = storedUnvan;
      }
    }

    // Kurum listesini yükle
    _loadInstitutions();
  }

  @override
  void dispose() {
    _firstNameC.dispose();
    _lastNameC.dispose();
    _cityC.dispose();
    _districtC.dispose();
    _addressC.dispose();
    _postalCodeC.dispose();
    _institutionC.dispose();
    _titleC.dispose();
    _tcKimlikC.dispose();
    _customUnvanC.dispose();
    super.dispose();
  }

  /// Kurumları sunucudan yükle.
  Future<void> _loadInstitutions() async {
    try {
      final datasource = ref.read(becayisRemoteDataSourceProvider);
      final list = await datasource.getInstitutions();
      if (mounted) {
        setState(() => _institutions = list);
      }
    } catch (_) {}
  }

  Future<void> _pickAndUploadAvatar() async {
    // Kaynak seçimi: Galeri veya Kamera
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Profil Fotoğrafı',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Galeriden Seç'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Kamera ile Çek'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;

    // Fotoğrafı kırpma (crop) — kare profil fotoğrafı için
    String imagePath = picked.path;
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        compressQuality: 75,
        maxWidth: 512,
        maxHeight: 512,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Profil Fotoğrafı Kırp',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            lockAspectRatio: true,
            hideBottomControls: false,
            cropStyle: CropStyle.circle,
          ),
          IOSUiSettings(
            title: 'Profil Fotoğrafı Kırp',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );
      if (cropped == null) return;
      imagePath = cropped.path;
    } catch (_) {
      // Kırpma başarısız olursa orijinal resmi kullan
    }

    await ref.read(profileProvider.notifier).uploadAvatar(imagePath);
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    // KVKK ve Kullanıcı Sözleşmesi kontrolü
    if (!_kvkkAccepted || !_userAgreementAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Devam etmek için KVKK ve Kullanıcı Sözleşmesini onaylamalısınız.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final user = ref.read(authProvider).currentUser;
    if (user == null) return;

    final fields = <String, dynamic>{
      'firstName': _firstNameC.text.trim(),
      'lastName': _lastNameC.text.trim(),
      'name': '${_firstNameC.text.trim()} ${_lastNameC.text.trim()}'.trim(),
      'city': _cityC.text.trim(),
      'district': _districtC.text.trim(),
      'address': _addressC.text.trim(),
      'postalCode': _postalCodeC.text.trim(),
      'institutionName': _institutionC.text.trim(),
      'title': _titleC.text.trim(),
      'tcKimlik': _tcKimlikC.text.trim(),
      if (_selectedEmploymentType != null)
        'employmentType': _selectedEmploymentType,
      if (_selectedHizmetSinifi != null) 'hizmetSinifi': _selectedHizmetSinifi,
      'unvan': _selectedUnvan == 'Diğer'
          ? _customUnvanC.text.trim()
          : _selectedUnvan,
      if (_selectedIstihdamTuru != null) 'istihdamTuru': _selectedIstihdamTuru,
      if (_selectedAtamaYontemi != null) 'atamaYontemi': _selectedAtamaYontemi,
      'isAriyor': _isAriyor,
      'kvkkAccepted': _kvkkAccepted,
      'userAgreementAccepted': _userAgreementAccepted,
    };

    final success = await ref
        .read(profileProvider.notifier)
        .updateProfile(user.id, fields);

    if (!mounted) return;

    if (success) {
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
          title: const Text('Bilgileriniz Kaydedildi!'),
          content: const Text(
            'Profil bilgileriniz başarıyla güncellendi.',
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileProvider);
    final user = ref.watch(authProvider).currentUser;
    final theme = Theme.of(context);

    // Başarı/hata mesajları
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (!mounted) return;
      if (next.error != null && next.error != prev?.error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error!),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Düzenle'),
        actions: [
          TextButton(
            onPressed: profileState.isLoading ? null : _saveProfile,
            child: profileState.isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Kaydet'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar ─────────────────────────────────
              Center(
                child: GestureDetector(
                  onTap: _pickAndUploadAvatar,
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      PremiumAvatar(
                        avatarUrl: user?.avatarUrl,
                        radius: 46,
                        isPremium: user?.isPremium ?? false,
                        fallbackIcon: Icons.person_rounded,
                        borderWidth: 3,
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.secondary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Fotoğrafı değiştirmek için dokunun',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.textHint,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // ── Kişisel Bilgiler ───────────────────────
              _sectionTitle(theme, 'Kişisel Bilgiler'),
              const SizedBox(height: 12),
              _buildTextField(_firstNameC, 'Ad', Icons.person_outline),
              _buildTextField(_lastNameC, 'Soyad', Icons.person_outline),
              _buildTextField(
                _tcKimlikC,
                'TC Kimlik No',
                Icons.badge_outlined,
                keyboardType: TextInputType.number,
                maxLength: 11,
                validator: _validateTcKimlik,
              ),

              const SizedBox(height: 24),

              // ── İletişim ─────────────────────────────
              _sectionTitle(theme, 'İletişim'),
              const SizedBox(height: 4),
              Text(
                'E-posta ve telefon değişikliği için doğrulama gereklidir.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textHint,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 8),
              _changeableField(
                theme,
                'E-posta',
                user?.email ?? '-',
                Icons.email_outlined,
                onChangeTap: () => _showChangeEmailDialog(context),
              ),
              _changeableField(
                theme,
                'Telefon',
                user?.effectivePhone ?? '-',
                Icons.phone_outlined,
                onChangeTap: () => _showChangePhoneDialog(context),
              ),

              const SizedBox(height: 24),

              // ── Çalışma Bilgileri ──────────────────────────
              _sectionTitle(theme, 'Çalışma Bilgileri'),
              const SizedBox(height: 12),
              _buildTextField(
                _institutionC,
                'Kurum Adı',
                Icons.business_outlined,
              ),
              _buildDropdown(theme),

              // ── Bakanlık / Kurum (Sunucudan) ───────────
              _buildPickerField(
                label: 'Bakanlık / Kurum',
                value: _institutionC.text.isNotEmpty
                    ? _institutionC.text
                    : null,
                icon: Icons.account_balance_outlined,
                onTap: () => _showInstitutionPicker(),
              ),

              // ── Bilgilerim Picker'ları ─────────────────
              _buildPickerField(
                label: 'Hizmet Sınıfı',
                value: _selectedHizmetSinifi,
                icon: Icons.account_tree_outlined,
                onTap: () => _showSearchablePicker(
                  title: 'Hizmet Sınıfı Seçin',
                  items: WorkInfoData.hizmetSiniflari,
                  selectedValue: _selectedHizmetSinifi,
                  onSelected: (val) => setState(() {
                    _selectedHizmetSinifi = val;
                    // Hizmet sınıfı değişince ünvanı sıfırla
                    if (_selectedUnvan != null &&
                        _selectedUnvan != 'Diğer' &&
                        !WorkInfoData.getUnvanlar(
                          val,
                        ).contains(_selectedUnvan)) {
                      _selectedUnvan = null;
                    }
                  }),
                ),
              ),
              _buildPickerField(
                label: 'Ünvan (Kadro)',
                value: _selectedUnvan == 'Diğer'
                    ? 'Diğer: ${_customUnvanC.text}'
                    : _selectedUnvan,
                icon: Icons.work_history_outlined,
                onTap: () {
                  final unvanList = _selectedHizmetSinifi != null
                      ? [
                          ...WorkInfoData.getUnvanlar(_selectedHizmetSinifi!),
                          'Diğer',
                        ]
                      : [...WorkInfoData.tumUnvanlar, 'Diğer'];
                  _showSearchablePicker(
                    title: 'Ünvan Seçin',
                    items: unvanList,
                    selectedValue: _selectedUnvan,
                    onSelected: (val) => setState(() {
                      _selectedUnvan = val;
                      if (val != 'Diğer') _customUnvanC.clear();
                    }),
                  );
                },
              ),
              // Diğer seçildiğinde manuel ünvan girişi
              if (_selectedUnvan == 'Diğer')
                _buildTextField(
                  _customUnvanC,
                  'Ünvanınızı Yazın',
                  Icons.edit_outlined,
                ),
              _buildPickerField(
                label: 'Atama Yöntemi',
                value: _selectedAtamaYontemi,
                icon: Icons.swap_horiz_outlined,
                onTap: () => _showSearchablePicker(
                  title: 'Atama Yöntemi Seçin',
                  items: WorkInfoData.atamaYontemleri,
                  selectedValue: _selectedAtamaYontemi,
                  onSelected: (val) =>
                      setState(() => _selectedAtamaYontemi = val),
                ),
              ),

              // ── İş Arıyorum Toggle ───────────────────
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'İş Arıyorum',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: const Text(
                  'Profilinizde iş aradığınızı belirtin',
                  style: TextStyle(fontSize: 12),
                ),
                secondary: const Icon(Icons.search_rounded),
                value: _isAriyor,
                onChanged: (val) => setState(() => _isAriyor = val),
              ),

              const SizedBox(height: 24),

              // ── Adres Bilgileri ────────────────────────
              _sectionTitle(theme, 'Adres Bilgileri'),
              const SizedBox(height: 12),
              CitySelector(
                initialCity: _cityC.text.isNotEmpty ? _cityC.text : null,
                initialDistrict: _districtC.text.isNotEmpty
                    ? _districtC.text
                    : null,
                cityLabel: 'İl',
                districtLabel: 'İlçe',
                onCityChanged: (city) => _cityC.text = city ?? '',
                onDistrictChanged: (district) =>
                    _districtC.text = district ?? '',
              ),
              _buildTextField(
                _addressC,
                'Açık Adres',
                Icons.home_outlined,
                maxLines: 2,
              ),
              _buildTextField(
                _postalCodeC,
                'Posta Kodu',
                Icons.markunread_mailbox_outlined,
                keyboardType: TextInputType.number,
                maxLength: 5,
              ),

              const SizedBox(height: 24),

              // ── Sözleşme Onayları ───────────────────────
              _sectionTitle(theme, 'Sözleşmeler'),
              const SizedBox(height: 8),
              _buildConsentCheckbox(
                theme,
                value: _kvkkAccepted,
                label: 'KVKK Aydınlatma Metni',
                linkLabel: 'ni okudum ve kabul ediyorum.',
                onChanged: (val) =>
                    setState(() => _kvkkAccepted = val ?? false),
                onLinkTap: () => _openLegalPage('kvkk'),
              ),
              _buildConsentCheckbox(
                theme,
                value: _userAgreementAccepted,
                label: 'Kullanıcı Sözleşmesi',
                linkLabel: 'ni okudum ve kabul ediyorum.',
                onChanged: (val) =>
                    setState(() => _userAgreementAccepted = val ?? false),
                onLinkTap: () => _openLegalPage('kullanici-sozlesmesi'),
              ),

              const SizedBox(height: 24),

              // ── Kaydet Butonu ───────────────────────────
              Container(
                decoration: BoxDecoration(
                  gradient: (_kvkkAccepted && _userAgreementAccepted)
                      ? AppColors.buttonGradient
                      : null,
                  borderRadius: BorderRadius.circular(12),
                  color: (!_kvkkAccepted || !_userAgreementAccepted)
                      ? AppColors.border
                      : null,
                ),
                child: ElevatedButton(
                  onPressed: profileState.isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    disabledBackgroundColor: Colors.transparent,
                    minimumSize: const Size.fromHeight(52),
                  ),
                  child: profileState.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : Text(
                          'Kaydet',
                          style: TextStyle(
                            color: (_kvkkAccepted && _userAgreementAccepted)
                                ? Colors.white
                                : AppColors.textHint,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // ── Widget Builders ─────────────────────────────────────

  Widget _sectionTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }

  // ── TC Kimlik No Doğrulama ──────────────────────────────

  String? _validateTcKimlik(String? value) {
    if (value == null || value.isEmpty) return null; // opsiyonel alan

    if (value.length != 11) return 'TC Kimlik No 11 haneli olmalıdır.';
    if (value.startsWith('0')) return 'TC Kimlik No 0 ile başlayamaz.';
    if (!RegExp(r'^[0-9]+$').hasMatch(value)) return 'Sadece rakam giriniz.';

    final digits = value.split('').map(int.parse).toList();

    // 10. hane kontrolü:
    // (1. + 3. + 5. + 7. + 9. hanelerin toplamı × 7
    //  − 2. + 4. + 6. + 8. hanelerin toplamı) mod 10 = 10. hane
    final oddSum = digits[0] + digits[2] + digits[4] + digits[6] + digits[8];
    final evenSum = digits[1] + digits[3] + digits[5] + digits[7];
    final check10 = (oddSum * 7 - evenSum) % 10;
    if (check10 != digits[9]) return 'Geçersiz TC Kimlik No.';

    // 11. hane kontrolü:
    // İlk 10 hanenin toplamı mod 10 = 11. hane
    int sum10 = 0;
    for (int i = 0; i < 10; i++) {
      sum10 += digits[i];
    }
    if (sum10 % 10 != digits[10]) return 'Geçersiz TC Kimlik No.';

    return null; // Geçerli
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLength: maxLength,
        maxLines: maxLines,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, size: 20),
          counterText: '',
        ),
      ),
    );
  }

  Widget _buildDropdown(ThemeData theme) {
    // Değerler küçük harf — admin panel & DB ile uyumlu
    const validValues = ['memur', 'isci', 'sozlesmeli'];
    final normalizedValue = _selectedEmploymentType?.toLowerCase();
    final safeValue = validValues.contains(normalizedValue)
        ? normalizedValue
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        // ignore: deprecated_member_use
        value: safeValue,
        decoration: const InputDecoration(
          labelText: 'Çalışma Türü',
          prefixIcon: Icon(Icons.badge_outlined, size: 20),
        ),
        items: const [
          DropdownMenuItem(value: 'memur', child: Text('Memur')),
          DropdownMenuItem(value: 'isci', child: Text('İşçi')),
          DropdownMenuItem(value: 'sozlesmeli', child: Text('Sözleşmeli')),
        ],
        onChanged: (val) => setState(() => _selectedEmploymentType = val),
      ),
    );
  }

  // ── Bilgilerim Picker Field ──────────────────────────────
  Widget _buildPickerField({
    required String label,
    required String? value,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon, size: 20),
            suffixIcon: const Icon(Icons.arrow_drop_down, size: 24),
          ),
          child: Text(
            value ?? 'Seçiniz',
            style: TextStyle(
              color: value != null ? null : AppColors.textHint,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  // ── Kurum Seçici (Sunucudan) ────────────────────────────
  void _showInstitutionPicker() {
    final searchC = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final query = searchC.text.toLowerCase();
            final filtered = query.isEmpty
                ? _institutions
                : _institutions.where((i) {
                    final name = (i['name'] as String?) ?? '';
                    return name.toLowerCase().contains(query);
                  }).toList();

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              builder: (_, scrollC) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Bakanlık / Kurum Seçin',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: searchC,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Kurum ara...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        isDense: true,
                      ),
                      onChanged: (_) => setSheetState(() {}),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(child: Text('Sonuç bulunamadı'))
                          : ListView.separated(
                              controller: scrollC,
                              itemCount: filtered.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (_, i) {
                                final inst = filtered[i];
                                final name = inst['name'] as String;
                                final selected = name == _institutionC.text;
                                return ListTile(
                                  dense: true,
                                  title: Text(
                                    name,
                                    style: TextStyle(
                                      fontWeight: selected
                                          ? FontWeight.w700
                                          : FontWeight.normal,
                                      color: selected
                                          ? AppColors.primary
                                          : null,
                                    ),
                                  ),
                                  trailing: selected
                                      ? const Icon(
                                          Icons.check,
                                          color: AppColors.primary,
                                        )
                                      : null,
                                  onTap: () {
                                    setState(() {
                                      _institutionC.text = name;
                                    });
                                    Navigator.pop(ctx);
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ── Searchable Bottom Sheet Picker ──────────────────────
  void _showSearchablePicker({
    required String title,
    required List<String> items,
    required String? selectedValue,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _SearchablePickerSheet(
          title: title,
          items: items,
          selectedValue: selectedValue,
          onSelected: (val) {
            onSelected(val);
            Navigator.pop(ctx);
          },
        );
      },
    );
  }

  Widget _changeableField(
    ThemeData theme,
    String label,
    String value,
    IconData icon, {
    required VoidCallback onChangeTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textHint),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: onChangeTap,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Değiştir',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── E-posta / Telefon Değiştirme ──────────────────────────

  void _showChangeEmailDialog(BuildContext context) {
    context.push('/profile/change-contact?type=email');
  }

  void _showChangePhoneDialog(BuildContext context) {
    context.push('/profile/change-contact?type=phone');
  }

  // ── Yasal Sayfa Açma ───────────────────────────────────────

  void _openLegalPage(String slug) {
    final url = '${ApiEndpoints.baseUrl}/$slug';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.8,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          builder: (_, scrollController) => Column(
            children: [
              // Handle bar
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textHint.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        slug == 'kvkk'
                            ? 'KVKK Aydınlatma Metni'
                            : 'Kullanıcı Sözleşmesi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slug == 'kvkk'
                              ? 'KVKK Aydınlatma Metni'
                              : 'Kullanıcı Sözleşmesi',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Bu metin admin yönetim panelinden düzenlenebilir.\n\n'
                          'İçeriği görüntülemek için:\n$url',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.info.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 18,
                                color: AppColors.info,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Sözleşme içeriği admin panelinden yönetilmektedir.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.info,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildConsentCheckbox(
    ThemeData theme, {
    required bool value,
    required String label,
    String? linkLabel,
    required ValueChanged<bool?> onChanged,
    VoidCallback? onLinkTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: value ? AppColors.success : AppColors.border,
            ),
            color: value
                ? AppColors.success.withValues(alpha: 0.05)
                : Colors.transparent,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Checkbox(
                value: value,
                onChanged: onChanged,
                activeColor: AppColors.success,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: onLinkTap != null && linkLabel != null
                    ? GestureDetector(
                        onTap: onLinkTap,
                        child: RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(
                                text: label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                              TextSpan(
                                text: '\'$linkLabel',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: value
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                  fontWeight: value
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Text(
                        label,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: value
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                          fontWeight: value ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────
// Searchable Picker Bottom Sheet (CitySelector benzeri)
// ──────────────────────────────────────────────────────────────
class _SearchablePickerSheet extends StatefulWidget {
  const _SearchablePickerSheet({
    required this.title,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
  });

  final String title;
  final List<String> items;
  final String? selectedValue;
  final ValueChanged<String> onSelected;

  @override
  State<_SearchablePickerSheet> createState() => _SearchablePickerSheetState();
}

class _SearchablePickerSheetState extends State<_SearchablePickerSheet> {
  final _searchC = TextEditingController();
  List<String> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = widget.items;
  }

  @override
  void dispose() {
    _searchC.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    setState(() {
      if (query.isEmpty) {
        _filtered = widget.items;
      } else {
        final q = query.toLowerCase();
        _filtered = widget.items
            .where((item) => item.toLowerCase().contains(q))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade400,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Title
          Text(
            widget.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _searchC,
              builder: (ctx, value, _) {
                return TextField(
                  controller: _searchC,
                  autofocus: true,
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    hintText: 'Arama yapın...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: value.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchC.clear();
                              _onSearch('');
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // List
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text('Sonuç bulunamadı'))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _filtered.length,
                    separatorBuilder: (_, i) =>
                        const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (_, index) {
                      final item = _filtered[index];
                      final isSelected = item == widget.selectedValue;
                      return ListTile(
                        title: Text(
                          item,
                          style: TextStyle(
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: isSelected ? AppColors.secondary : null,
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle,
                                color: AppColors.secondary,
                                size: 22,
                              )
                            : null,
                        onTap: () => widget.onSelected(item),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
