import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Kamulog V2 — Arama Motorlu Şehir/İlçe Seçici Widget.
///
/// Türkiye'nin 81 ili ve ilçelerini `assets/turkey_cities.json`'dan yükler.
/// Kullanıcı arayarak hızlı seçim yapabilir (Autocomplete).
class CitySelector extends StatefulWidget {
  const CitySelector({
    super.key,
    required this.onCityChanged,
    this.onDistrictChanged,
    this.initialCity,
    this.initialDistrict,
    this.showDistrict = true,
    this.cityLabel = 'Şehir',
    this.districtLabel = 'İlçe',
    this.isRequired = false,
  });

  /// Şehir değiştiğinde çağrılır.
  final ValueChanged<String?> onCityChanged;

  /// İlçe değiştiğinde çağrılır.
  final ValueChanged<String?>? onDistrictChanged;

  /// Başlangıç şehri.
  final String? initialCity;

  /// Başlangıç ilçesi.
  final String? initialDistrict;

  /// İlçe seçimi gösterilsin mi?
  final bool showDistrict;

  /// Şehir label'ı.
  final String cityLabel;

  /// İlçe label'ı.
  final String districtLabel;

  /// Zorunlu alan mı?
  final bool isRequired;

  @override
  State<CitySelector> createState() => _CitySelectorState();
}

class _CitySelectorState extends State<CitySelector> {
  Map<String, List<String>> _citiesData = {};
  List<String> _allCities = [];
  List<String> _districts = [];
  bool _isLoading = true;

  String? _selectedCity;
  // ignore: unused_field
  String? _selectedDistrict;

  late TextEditingController _cityController;
  late TextEditingController _districtController;

  @override
  void initState() {
    super.initState();
    _selectedCity = widget.initialCity;
    _selectedDistrict = widget.initialDistrict;
    _cityController = TextEditingController(text: widget.initialCity ?? '');
    _districtController = TextEditingController(
      text: widget.initialDistrict ?? '',
    );
    _loadCities();
  }

  @override
  void dispose() {
    _cityController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    try {
      final jsonString = await rootBundle.loadString(
        'assets/turkey_cities.json',
      );
      final Map<String, dynamic> decoded = json.decode(jsonString);
      final Map<String, List<String>> result = {};
      for (final entry in decoded.entries) {
        result[entry.key] = (entry.value as List)
            .map((e) => e.toString())
            .toList();
      }
      if (mounted) {
        setState(() {
          _citiesData = result;
          _allCities = result.keys.toList()..sort();
          _isLoading = false;

          // Başlangıç şehrine göre ilçeleri yükle
          if (_selectedCity != null && result.containsKey(_selectedCity)) {
            _districts = result[_selectedCity]!;
          }
        });
      }
    } catch (e) {
      debugPrint('CitySelector: cities JSON yüklenemedi: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _onCitySelected(String city) {
    setState(() {
      _selectedCity = city;
      _cityController.text = city;
      _selectedDistrict = null;
      _districtController.text = '';
      _districts = _citiesData[city] ?? [];
    });
    widget.onCityChanged(city);
    widget.onDistrictChanged?.call(null);
  }

  void _onDistrictSelected(String district) {
    setState(() {
      _selectedDistrict = district;
      _districtController.text = district;
    });
    widget.onDistrictChanged?.call(district);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Şehir Seçici ──────────────────────────
        _buildCityAutocomplete(),

        if (widget.showDistrict && _districts.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildDistrictAutocomplete(),
        ],
      ],
    );
  }

  Widget _buildCityAutocomplete() {
    return Autocomplete<String>(
      optionsBuilder: (textEditingValue) {
        if (textEditingValue.text.isEmpty) return _allCities;
        final query = textEditingValue.text.toLowerCase();
        return _allCities
            .where((c) => c.toLowerCase().contains(query))
            .toList();
      },
      displayStringForOption: (option) => option,
      initialValue: _cityController.value,
      onSelected: _onCitySelected,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        // Sync controller
        _cityController = controller;
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: widget.cityLabel,
            hintText: 'Şehir ara...',
            prefixIcon: const Icon(Icons.location_city_rounded, size: 20),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      controller.clear();
                      setState(() {
                        _selectedCity = null;
                        _selectedDistrict = null;
                        _districts = [];
                      });
                      widget.onCityChanged(null);
                      widget.onDistrictChanged?.call(null);
                    },
                  )
                : null,
          ),
          validator: widget.isRequired
              ? (v) => v == null || v.trim().isEmpty ? 'Şehir seçiniz' : null
              : null,
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return _buildOptionsView(options, onSelected);
      },
    );
  }

  Widget _buildDistrictAutocomplete() {
    return Autocomplete<String>(
      optionsBuilder: (textEditingValue) {
        if (textEditingValue.text.isEmpty) return _districts;
        final query = textEditingValue.text.toLowerCase();
        return _districts
            .where((d) => d.toLowerCase().contains(query))
            .toList();
      },
      displayStringForOption: (option) => option,
      initialValue: _districtController.value,
      onSelected: _onDistrictSelected,
      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
        _districtController = controller;
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: widget.districtLabel,
            hintText: 'İlçe ara...',
            prefixIcon: const Icon(Icons.map_rounded, size: 20),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () {
                      controller.clear();
                      setState(() => _selectedDistrict = null);
                      widget.onDistrictChanged?.call(null);
                    },
                  )
                : null,
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return _buildOptionsView(options, onSelected);
      },
    );
  }

  Widget _buildOptionsView(
    Iterable<String> options,
    AutocompleteOnSelected<String> onSelected,
  ) {
    return Align(
      alignment: Alignment.topLeft,
      child: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          constraints: const BoxConstraints(maxHeight: 240),
          width: MediaQuery.of(context).size.width - 48,
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border, width: 1),
          ),
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 4),
            shrinkWrap: true,
            itemCount: options.length,
            itemBuilder: (context, index) {
              final option = options.elementAt(index);
              return InkWell(
                onTap: () => onSelected(option),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Text(
                    option,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
