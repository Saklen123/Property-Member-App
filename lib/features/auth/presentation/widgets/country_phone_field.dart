import 'package:flutter/material.dart';

class CountryPhoneField extends StatefulWidget {
  const CountryPhoneField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.validator,
    this.label = 'Mobile Number',
    this.hint = 'e.g. 9876543210',
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? Function(String?) validator;
  final String label;
  final String hint;

  @override
  State<CountryPhoneField> createState() => _CountryPhoneFieldState();
}

class _CountryPhoneFieldState extends State<CountryPhoneField> {
  static const _countries = <_Country>[
    _Country('IN', '+91', 'India'),
    _Country('US', '+1', 'United States'),
    _Country('AE', '+971', 'United Arab Emirates'),
    _Country('GB', '+44', 'United Kingdom'),
    _Country('CA', '+1', 'Canada'),
    _Country('AU', '+61', 'Australia'),
    _Country('SG', '+65', 'Singapore'),
    _Country('MY', '+60', 'Malaysia'),
    _Country('SA', '+966', 'Saudi Arabia'),
    _Country('QA', '+974', 'Qatar'),
    _Country('KW', '+965', 'Kuwait'),
    _Country('BH', '+973', 'Bahrain'),
    _Country('OM', '+968', 'Oman'),
    _Country('PK', '+92', 'Pakistan'),
    _Country('BD', '+880', 'Bangladesh'),
    _Country('LK', '+94', 'Sri Lanka'),
    _Country('NP', '+977', 'Nepal'),
    _Country('AF', '+93', 'Afghanistan'),
    _Country('CN', '+86', 'China'),
    _Country('JP', '+81', 'Japan'),
    _Country('KR', '+82', 'South Korea'),
    _Country('HK', '+852', 'Hong Kong'),
    _Country('TW', '+886', 'Taiwan'),
    _Country('TH', '+66', 'Thailand'),
    _Country('VN', '+84', 'Vietnam'),
    _Country('PH', '+63', 'Philippines'),
    _Country('ID', '+62', 'Indonesia'),
    _Country('DE', '+49', 'Germany'),
    _Country('FR', '+33', 'France'),
    _Country('IT', '+39', 'Italy'),
    _Country('ES', '+34', 'Spain'),
    _Country('NL', '+31', 'Netherlands'),
    _Country('BE', '+32', 'Belgium'),
    _Country('CH', '+41', 'Switzerland'),
    _Country('AT', '+43', 'Austria'),
    _Country('SE', '+46', 'Sweden'),
    _Country('NO', '+47', 'Norway'),
    _Country('DK', '+45', 'Denmark'),
    _Country('FI', '+358', 'Finland'),
    _Country('IE', '+353', 'Ireland'),
    _Country('NZ', '+64', 'New Zealand'),
    _Country('ZA', '+27', 'South Africa'),
    _Country('BR', '+55', 'Brazil'),
    _Country('MX', '+52', 'Mexico'),
    _Country('AR', '+54', 'Argentina'),
    _Country('CL', '+56', 'Chile'),
    _Country('CO', '+57', 'Colombia'),
    _Country('PE', '+51', 'Peru'),
    _Country('TR', '+90', 'Turkey'),
    _Country('IL', '+972', 'Israel'),
    _Country('EG', '+20', 'Egypt'),
    _Country('NG', '+234', 'Nigeria'),
    _Country('KE', '+254', 'Kenya'),
    _Country('GH', '+233', 'Ghana'),
    _Country('UG', '+256', 'Uganda'),
    _Country('TZ', '+255', 'Tanzania'),
  ];

  late final TextEditingController _numberController;
  late _Country _selectedCountry;
  String _lastEmittedValue = '';

  @override
  void initState() {
    super.initState();
    _selectedCountry = _countryForValue(widget.value) ?? _countries.first;
    _numberController = TextEditingController(
      text: _nationalNumber(widget.value, _selectedCountry),
    );
    _lastEmittedValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant CountryPhoneField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == _lastEmittedValue) return;
    _lastEmittedValue = widget.value;
    final country = _countryForValue(widget.value);
    if (country != null) _selectedCountry = country;
    final number = _nationalNumber(widget.value, _selectedCountry);
    if (_numberController.text != number) _numberController.text = number;
  }

  @override
  void dispose() {
    _numberController.dispose();
    super.dispose();
  }

  _Country? _countryForValue(String value) {
    for (final country in _countries) {
      if (value.startsWith(country.dialCode)) return country;
    }
    return null;
  }

  String _nationalNumber(String value, _Country country) {
    if (value.startsWith(country.dialCode)) {
      return value.substring(country.dialCode.length).trim();
    }
    return value;
  }

  String _currentValue() {
    final number = _numberController.text.trim();
    return number.isEmpty
        ? _selectedCountry.dialCode
        : '${_selectedCountry.dialCode} $number';
  }

  Future<_Country?> _chooseCountry() async {
    final searchController = TextEditingController();
    final country = await showModalBottomSheet<_Country>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        var query = '';
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final normalizedQuery = query.trim().toLowerCase();
            final countries = _countries
                .where(
                  (item) =>
                      normalizedQuery.isEmpty ||
                      item.name.toLowerCase().contains(normalizedQuery) ||
                      item.dialCode.contains(normalizedQuery) ||
                      item.code.toLowerCase().contains(normalizedQuery),
                )
                .toList(growable: false);
            return SafeArea(
              top: false,
              child: FractionallySizedBox(
                heightFactor: 0.78,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(22),
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: Column(
                    children: [
                      Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFD8DED9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 17),
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Select country code',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: searchController,
                        onChanged: (value) =>
                            setSheetState(() => query = value),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search_rounded),
                          hintText: 'Search country',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.builder(
                          itemCount: countries.length,
                          itemBuilder: (context, index) {
                            final item = countries[index];
                            return Material(
                              color: Colors.transparent,
                              child: ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Text(
                                  _flag(item.code),
                                  style: const TextStyle(fontSize: 22),
                                ),
                                title: Text(item.name),
                                trailing: Text(item.dialCode),
                                onTap: () => Navigator.pop(context, item),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
    searchController.dispose();
    return country;
  }

  String _flag(String code) => String.fromCharCodes(
        code.codeUnits.map((character) => 127397 + character),
      );

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: widget.value,
      validator: widget.validator,
      builder: (field) {
        void emitValue() {
          final value = _currentValue();
          _lastEmittedValue = value;
          field.didChange(value);
          widget.onChanged(value);
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 7),
              child: Text(
                widget.label,
                style: const TextStyle(
                  color: Color(0xFF202923),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: field.hasError
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFD1D5D2),
                ),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () async {
                      final country = await _chooseCountry();
                      if (country == null || !mounted) return;
                      setState(() => _selectedCountry = country);
                      emitValue();
                    },
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          Text(
                            _flag(_selectedCountry.code),
                            style: const TextStyle(fontSize: 17),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _selectedCountry.dialCode,
                            style: const TextStyle(
                              color: Color(0xFF202923),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Color(0xFF69736B),
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 28,
                    width: 1,
                    color: const Color(0xFFE0E4E1),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _numberController,
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => emitValue(),
                      decoration: InputDecoration(
                        hintText: widget.hint,
                        hintStyle: const TextStyle(
                          color: Color(0xFF929A94),
                          fontSize: 13,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (field.errorText != null)
              Padding(
                padding: const EdgeInsets.only(left: 10, top: 5),
                child: Text(
                  field.errorText!,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 12,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _Country {
  const _Country(this.code, this.dialCode, this.name);

  final String code;
  final String dialCode;
  final String name;
}
