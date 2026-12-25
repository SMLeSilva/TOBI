import 'dart:async';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tob/weather_service.dart';

import 'app_texts.dart';
import 'services/date_text_formatter.dart';
import 'services/language_storage.dart';
import 'services/location_service.dart';

/// Largura máxima do conteúdo em telas largas.
const double _maxContentWidth = 640;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final systemLocale = WidgetsBinding.instance.platformDispatcher.locale;
  final savedLanguage = await LanguageStorage().load();
  runApp(
    WeatherForecastApp(
      initialLanguage: savedLanguage ?? AppLanguage.fromLocale(systemLocale),
    ),
  );
}

class WeatherForecastApp extends StatefulWidget {
  final AppLanguage initialLanguage;

  const WeatherForecastApp({super.key, required this.initialLanguage});

  @override
  State<WeatherForecastApp> createState() => _WeatherForecastAppState();
}

class _WeatherForecastAppState extends State<WeatherForecastApp> {
  late AppLanguage _language = widget.initialLanguage;

  void _changeLanguage(AppLanguage language) {
    setState(() => _language = language);
    LanguageStorage().save(language);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppTexts.of(_language).appTitle,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: WeatherForecastScreen(
        language: _language,
        onLanguageChanged: _changeLanguage,
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WeatherForecastScreen extends StatefulWidget {
  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;

  const WeatherForecastScreen({
    super.key,
    required this.language,
    required this.onLanguageChanged,
  });

  @override
  State<WeatherForecastScreen> createState() => _WeatherForecastScreenState();
}

class _WeatherForecastScreenState extends State<WeatherForecastScreen> {
  final TextEditingController _dateController = TextEditingController();

  WeatherProbabilityData? _weatherProbabilityData;

  final WeatherService _weatherService = WeatherService();
  final LocationService _locationService = LocationService();

  List<Map<String, String>> _countries = [];
  List<Map<String, String>> _states = [];
  List<String> _cities = [];

  Map<String, String>? _selectedCountry;
  Map<String, String>? _selectedState;
  String? _selectedCity;

  bool _isLoadingCountries = true;
  bool _isLoadingStates = false;
  bool _isLoadingCities = false;
  bool _isFetchingWeather = false;

  DateTime? _displayDate;

  AppTexts get _texts => AppTexts.of(widget.language);

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  void _changeLanguage(AppLanguage language) {
    if (language == widget.language) return;

    // Uma data incompleta não tem como ser convertida para o outro formato.
    final typedDate = _texts.parseDate(_dateController.text);
    _dateController.text = typedDate == null
        ? ''
        : AppTexts.of(language).formatDate(typedDate);

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    widget.onLanguageChanged(language);
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await _locationService.getCountries();
      setState(() {
        _countries = countries;
        _isLoadingCountries = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingCountries = false;
      });
      _showErrorSnackBar(_texts.errorLoadingCountries);
    }
  }

  Future<void> _loadStates(String countryIso2) async {
    setState(() {
      _isLoadingStates = true;
      _states = [];
      _cities = [];
      _selectedState = null;
      _selectedCity = null;
    });
    try {
      final states = await _locationService.getStatesOfCountry(countryIso2);
      setState(() {
        _states = states;
        _isLoadingStates = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingStates = false;
      });
      _showErrorSnackBar(_texts.errorLoadingStates);
    }
  }

  Future<void> _loadCities(String countryIso2, String stateIso2) async {
    setState(() {
      _isLoadingCities = true;
      _cities = [];
      _selectedCity = null;
    });
    try {
      final cities = await _locationService.getCitiesOfState(
        countryIso2,
        stateIso2,
      );
      setState(() {
        _cities = cities;
        _isLoadingCities = false;
      });
    } catch (e) {
      setState(() {
        _isLoadingCities = false;
      });
      _showErrorSnackBar(_texts.errorLoadingCities);
    }
  }

  void _showErrorSnackBar(String message) {
    final isWide = MediaQuery.sizeOf(context).width > _maxContentWidth + 40;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        width: isWide ? _maxContentWidth : null,
        margin: isWide
            ? null
            : const EdgeInsets.only(left: 16, right: 16, bottom: 16),
        elevation: 4.0,
        action: SnackBarAction(
          label: _texts.close,
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
      ),
    );
  }

  Future<void> _getWeatherProbability() async {
    if (_selectedCity == null) {
      _showErrorSnackBar(_texts.selectLocation);
      return;
    }

    var date = DateTime.now();

    if (_dateController.text.isNotEmpty) {
      if (!_texts.hasDateFormat(_dateController.text)) {
        _showErrorSnackBar(_texts.invalidDateFormat);
        return;
      }
      final typedDate = _texts.parseDate(_dateController.text);
      if (typedDate == null) {
        _showErrorSnackBar(_texts.invalidDate);
        return;
      }
      date = typedDate;
    }

    setState(() {
      _displayDate = date;
      _isFetchingWeather = true;
    });

    try {
      final coordinates = await _locationService.getCityCoordinates(
        _selectedCity!,
      );
      if (coordinates == null) {
        _showErrorSnackBar('${_texts.coordinatesNotFound} $_selectedCity.');
        setState(() => _isFetchingWeather = false);
        return;
      }

      // A API espera YYYYMMDD, independente do idioma da tela.
      final formattedDate =
          '${date.year.toString().padLeft(4, '0')}'
          '${date.month.toString().padLeft(2, '0')}'
          '${date.day.toString().padLeft(2, '0')}';

      final weatherData = await _weatherService.getWeatherProbability(
        latitude: coordinates['lat']!,
        longitude: coordinates['long']!,
        date: formattedDate,
      );

      setState(() {
        _weatherProbabilityData = weatherData;
      });
    } catch (e) {
      _showErrorSnackBar('${_texts.errorFetchingForecast} ${e.toString()}');
    } finally {
      setState(() {
        _isFetchingWeather = false;
        _showInfoDialog(context);
      });
    }
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          backgroundColor: const Color.fromRGBO(255, 255, 255, 0.95),
          contentPadding: const EdgeInsets.all(24.0),
          constraints: const BoxConstraints(minWidth: 280, maxWidth: 440),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insights_rounded,
                color: Color(0xFF4A90E2),
                size: 50,
              ),
              const SizedBox(height: 16),
              Text(
                _texts.aboutTitle,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2C3E50),
                ),
              ),
              const SizedBox(height: 12),
              Text.rich(
                TextSpan(
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF34495E),
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(text: _texts.aboutIntro),
                    TextSpan(
                      text: _texts.aboutPeriod,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: _texts.aboutProvidedBy),
                    const TextSpan(
                      text: 'NASA POWER.',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          actions: <Widget>[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A90E2),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                ),
                child: Text(
                  _texts.gotIt,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                onPressed: () {
                  Navigator.of(context).pop();
                },
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB3D9FF), Color(0xFF87CEEB)],
          ),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 40),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 80, child: _buildLanguageToggle()),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _texts.screenTitle,
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2C3E50),
                            ),
                          ),
                        ),
                        Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                            color: Colors.yellow,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.wb_sunny,
                            size: 50,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    _buildDropdown<Map<String, String>>(
                      hint: _texts.country,
                      hintIcon: Icons.public_rounded,
                      value: _selectedCountry,
                      items: _countries,
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() {
                          _selectedCountry = value;
                        });
                        _loadStates(value['iso2']!);
                      },
                      isLoading: _isLoadingCountries,
                      itemBuilder: (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item['name']!),
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildDropdown<Map<String, String>>(
                      hint: _texts.state,
                      hintIcon: Icons.location_on_rounded,
                      value: _selectedState,
                      items: _states,
                      onChanged: _selectedCountry == null
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() {
                                _selectedState = value;
                              });
                              _loadCities(
                                _selectedCountry!['iso2']!,
                                value['iso2']!,
                              );
                            },
                      isLoading: _isLoadingStates,
                      itemBuilder: (item) => DropdownMenuItem(
                        value: item,
                        child: Text(item['name']!),
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildDropdown<String>(
                      hint: _texts.city,
                      hintIcon: Icons.location_city_rounded,
                      value: _selectedCity,
                      items: _cities,
                      onChanged: _selectedState == null
                          ? null
                          : (value) {
                              if (value == null) return;
                              setState(() {
                                _selectedCity = value;
                              });
                            },
                      isLoading: _isLoadingCities,
                      itemBuilder: (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    ),
                    const SizedBox(height: 15),
                    _buildDateField(_texts.dateLabel, _dateController),
                    const SizedBox(height: 25),
                    ElevatedButton(
                      onPressed: _isFetchingWeather
                          ? null
                          : _getWeatherProbability,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4A90E2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: _isFetchingWeather
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : Text(
                              _texts.checkForecast,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                    const SizedBox(height: 25),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(255, 255, 255, 0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color.fromRGBO(0, 0, 0, 0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            _weatherProbabilityData != null
                                ? '${_texts.formatNumber(_weatherProbabilityData!.temperature)}°C'
                                : '--°C',
                            style: const TextStyle(
                              fontSize: 48,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2C3E50),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _selectedCity != null && _selectedState != null
                                ? "${_selectedCity!}, ${_selectedState!["name"]!}"
                                : _texts.enterLocation,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF7F8C8D),
                            ),
                          ),
                          if (_weatherProbabilityData != null &&
                              _displayDate != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 4.0),
                              child: Text(
                                _texts.formatDate(_displayDate!),
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Color(0xFF95A5A6),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 15),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color.fromRGBO(255, 255, 255, 0.9),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _texts.historicalSummary,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2C3E50),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _weatherProbabilityData?.message ??
                                      _texts.waitingForData,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF7F8C8D),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_weatherProbabilityData != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 15.0),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: const Color.fromRGBO(255, 255, 255, 0.9),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 10,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _texts.additionalDetails,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2C3E50),
                                ),
                              ),
                              const SizedBox(height: 10),
                              _buildInfoRow(
                                Icons.air,
                                Colors.blueGrey,
                                _texts.wind,
                                '${_texts.formatNumber(_weatherProbabilityData!.wind)} m/s',
                              ),
                              _buildInfoRow(
                                Icons.water_drop_outlined,
                                Colors.lightBlue,
                                _texts.precipitation,
                                '${_texts.formatNumber(_weatherProbabilityData!.precip)} ${_texts.precipitationUnit}',
                              ),
                              _buildInfoRow(
                                Icons.ac_unit,
                                Colors.cyan,
                                _texts.chanceOfCold,
                                '${_texts.formatNumber(_weatherProbabilityData!.veryColdProbability)}%',
                              ),
                              _buildInfoRow(
                                Icons.local_fire_department_outlined,
                                Colors.deepOrange,
                                _texts.chanceOfHeat,
                                '${_texts.formatNumber(_weatherProbabilityData!.veryHotProbability)}%',
                              ),
                              const Divider(height: 20, thickness: 1),
                              _buildInfoRow(
                                Icons.check_circle_outline,
                                Colors.green,
                                _texts.dataQuality,
                                _weatherProbabilityData!.qualityMessage,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageToggle() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _buildLanguageButton('PT', AppLanguage.pt),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('|', style: TextStyle(color: Color(0xFF2C3E50))),
        ),
        _buildLanguageButton('EN', AppLanguage.en),
      ],
    );
  }

  Widget _buildLanguageButton(String label, AppLanguage language) {
    final isSelected = language == widget.language;
    return Semantics(
      selected: isSelected,
      child: TextButton(
        onPressed: () => _changeLanguage(language),
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF2C3E50),
          minimumSize: const Size(44, 36),
          padding: EdgeInsets.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    Color iconColor,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: Color(0xFF2C3E50),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF34495E),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String hint,
    required IconData hintIcon,
    required T? value,
    required List<T> items,
    required void Function(T?)? onChanged,
    required bool isLoading,
    required DropdownMenuItem<T> Function(T) itemBuilder,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: onChanged != null
              ? [
                  const Color.fromRGBO(255, 255, 255, 0.95),
                  const Color.fromRGBO(255, 255, 255, 0.85),
                ]
              : [const Color(0x99EEEEEE), const Color(0x66E0E0E0)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: onChanged != null
              ? const Color(0x4D4A90E2)
              : const Color(0x4D9E9E9E),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0x264A90E2),
            blurRadius: 12,
            offset: const Offset(0, 4),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: const Color.fromRGBO(255, 255, 255, 0.8),
            blurRadius: 8,
            offset: const Offset(-2, -2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: DropdownButtonFormField<T>(
        initialValue: value,
        items: items.map(itemBuilder).toList(),
        onChanged: isLoading ? null : onChanged,
        isExpanded: true,
        icon: isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4A90E2)),
                ),
              )
            : Icon(
                Icons.keyboard_arrow_down_rounded,
                color: onChanged != null
                    ? const Color(0xFF4A90E2)
                    : Colors.grey.shade500,
                size: 28,
              ),
        iconSize: 28,
        elevation: 8,
        dropdownColor: Colors.white,
        menuMaxHeight: 300,
        decoration: InputDecoration(
          prefixIcon: isLoading
              ? Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        onChanged != null
                            ? const Color(0xFF4A90E2)
                            : Colors.grey.shade400,
                      ),
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Icon(
                    hintIcon,
                    color: onChanged != null
                        ? const Color(0xFF4A90E2)
                        : Colors.grey.shade400,
                    size: 22,
                  ),
                ),
          hintText: hint,
          hintStyle: TextStyle(
            color: onChanged != null
                ? const Color(0xFF7F8C8D)
                : Colors.grey.shade500,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFF4A90E2), width: 2),
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),
        style: TextStyle(
          fontSize: 16,
          color: onChanged != null
              ? const Color(0xFF2C3E50)
              : Colors.grey.shade600,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildDateField(String label, TextEditingController controller) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(255, 255, 255, 0.95),
            Color.fromRGBO(255, 255, 255, 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x4D4A90E2), width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x264A90E2),
            blurRadius: 12,
            offset: Offset(0, 4),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Color.fromRGBO(255, 255, 255, 0.8),
            blurRadius: 8,
            offset: Offset(-2, -2),
            spreadRadius: 0,
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        decoration: InputDecoration(
          prefixIcon: const Padding(
            padding: EdgeInsets.all(12.0),
            child: Icon(
              Icons.calendar_today_rounded,
              color: Color(0xFF4A90E2),
              size: 22,
            ),
          ),
          labelText: label,
          labelStyle: const TextStyle(
            color: Color(0xFF7F8C8D),
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: Color(0xFF4A90E2), width: 2),
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),
        style: const TextStyle(
          fontSize: 16,
          color: Color(0xFF2C3E50),
          fontWeight: FontWeight.w500,
        ),
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          DateTextFormatter(dayFirst: _texts.dayFirst),
        ],
      ),
    );
  }
}
