import 'dart:async';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../core/services/places_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class PlacesAutocompleteField extends StatefulWidget {
  final String? label;
  final String? hint;
  final ValueChanged<PlaceDetails> onPlaceSelected;
  final String? initialValue;

  const PlacesAutocompleteField({
    super.key,
    this.label,
    this.hint,
    required this.onPlaceSelected,
    this.initialValue,
  });

  @override
  State<PlacesAutocompleteField> createState() =>
      _PlacesAutocompleteFieldState();
}

class _PlacesAutocompleteFieldState extends State<PlacesAutocompleteField> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  List<PlacePrediction> _predictions = [];
  bool _loading = false;
  bool _showDropdown = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _controller.text = widget.initialValue!;
    }
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        // Small delay so tap on suggestion registers before hiding
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => _showDropdown = false);
        });
      }
    });
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() { _predictions = []; _showDropdown = false; });
      return;
    }
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => _search(value),
    );
  }

  Future<void> _search(String query) async {
    setState(() => _loading = true);
    final results = await PlacesService.autocomplete(query);
    if (!mounted) return;
    setState(() {
      _predictions = results;
      _loading = false;
      _showDropdown = results.isNotEmpty;
    });
  }

  Future<void> _selectPrediction(PlacePrediction prediction) async {
    setState(() { _showDropdown = false; _loading = true; });
    _controller.text = prediction.description;
    _focusNode.unfocus();

    final details = await PlacesService.getDetails(prediction.placeId);
    if (!mounted) return;
    setState(() => _loading = false);
    if (details != null) widget.onPlaceSelected(details);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.label != null) ...[
          Text(widget.label!, style: AppTypography.labelMedium),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Input field
        TextFormField(
          controller: _controller,
          focusNode: _focusNode,
          onChanged: _onChanged,
          style: AppTypography.bodyMedium,
          decoration: InputDecoration(
            hintText: widget.hint ?? 'Search address…',
            prefixIcon: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Icon(
                PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                size: 18,
                color: AppColors.muted,
              ),
            ),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 48, minHeight: 48),
            suffixIcon: _loading
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),

        // Suggestions dropdown
        if (_showDropdown && _predictions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: AppRadius.mdBr,
              border: Border.all(color: AppColors.divider),
              boxShadow: AppShadows.lg,
            ),
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _predictions.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final p = _predictions[i];
                return InkWell(
                  onTap: () => _selectPrediction(p),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIcons.mapPin(PhosphorIconsStyle.fill),
                          size: 16,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.mainText,
                                style: AppTypography.labelMedium,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (p.secondaryText.isNotEmpty)
                                Text(
                                  p.secondaryText,
                                  style: AppTypography.bodySmall.copyWith(
                                    letterSpacing: 0,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
