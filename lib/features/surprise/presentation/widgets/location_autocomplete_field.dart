import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_layout.dart';

class LocationAutocompleteField extends StatefulWidget {
  final String? initialValue;
  final ValueChanged<String> onSelected;
  final String? errorText;

  const LocationAutocompleteField({
    super.key,
    this.initialValue,
    required this.onSelected,
    this.errorText,
  });

  @override
  State<LocationAutocompleteField> createState() =>
      _LocationAutocompleteFieldState();
}

class _LocationAutocompleteFieldState extends State<LocationAutocompleteField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  Timer? _debounce;
  List<_Place> _suggestions = [];
  bool _loading = false;
  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _controller.text = widget.initialValue!;
    }
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        setState(() => _showSuggestions = false);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _suggestions = [];
        _showSuggestions = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(value));
  }

  Future<void> _search(String query) async {
    setState(() => _loading = true);
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': query,
        'format': 'json',
        'addressdetails': '1',
        'limit': '5',
        'accept-language': Localizations.localeOf(context).languageCode,
      });
      final resp = await http.get(
        uri,
        headers: {'User-Agent': 'SurpriseMe/1.0'},
      );
      if (!mounted) return;
      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as List<dynamic>;
        setState(() {
          _suggestions = data.map((e) => _Place.fromJson(e)).toList();
          _showSuggestions = _suggestions.isNotEmpty;
        });
      }
    } catch (_) {
      // silently fail — user can still type manually
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _select(_Place place) {
    _controller.text = place.displayName;
    _focusNode.unfocus();
    setState(() {
      _suggestions = [];
      _showSuggestions = false;
    });
    widget.onSelected(place.displayName);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LabeledField(
          label: '${context.l10n.elementTypeLocation} *',
          error: widget.errorText,
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            style: AppTheme.body,
            onChanged: (v) {
              _onChanged(v);
              widget.onSelected(v);
            },
            decoration: InputDecoration(
              hintText: context.l10n.locationHint,
              suffixIcon: _loading
                  ? const Padding(
                      padding: EdgeInsets.all(15),
                      child: SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : const Icon(Icons.place_outlined, size: 21),
            ),
          ),
        ),
        if (_showSuggestions) ...[
          const SizedBox(height: 8),
          Material(
            color: AppTheme.grey,
            borderRadius: BorderRadius.circular(AppTheme.radiusField),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final place in _suggestions) _buildSuggestion(place),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSuggestion(_Place place) {
    return InkWell(
      onTap: () => _select(place),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        child: Row(
          children: [
            const Icon(Icons.place_outlined, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: AppTheme.section.copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (place.address.isNotEmpty)
                    Text(
                      place.address,
                      style: AppTheme.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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

class _Place {
  final String displayName;
  final String name;
  final String address;

  _Place({
    required this.displayName,
    required this.name,
    required this.address,
  });

  factory _Place.fromJson(Map<String, dynamic> json) {
    final addr = json['address'] as Map<String, dynamic>? ?? {};

    // Build a clean short name from the most relevant fields
    final nameParts = <String>[];
    for (final key in [
      'tourism',
      'amenity',
      'building',
      'shop',
      'historic',
      'leisure',
      'name',
      'road',
      'house_number',
    ]) {
      final v = addr[key] as String?;
      if (v != null && v.isNotEmpty) {
        nameParts.add(v);
        break;
      }
    }
    final rawName = json['name'] as String? ?? '';
    final shortName = nameParts.isNotEmpty ? nameParts.first : rawName;

    // Build address line: city + postcode + country
    final addrParts = <String>[];
    final city =
        addr['city'] as String? ??
        addr['town'] as String? ??
        addr['village'] as String? ??
        addr['municipality'] as String?;
    if (city != null) addrParts.add(city);
    final postcode = addr['postcode'] as String?;
    if (postcode != null) addrParts.add(postcode);
    final country = addr['country'] as String?;
    if (country != null) addrParts.add(country);

    // Clean display name: remove long OSM suffixes after the 2nd comma
    final full = json['display_name'] as String? ?? '';
    final parts = full.split(', ');
    final displayName = parts.length > 3 ? parts.take(4).join(', ') : full;

    return _Place(
      displayName: displayName,
      name: shortName.isNotEmpty
          ? shortName
          : (parts.isNotEmpty ? parts.first : full),
      address: addrParts.join(', '),
    );
  }
}
