import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../core/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/app_state_widget.dart';
import '../../widgets/report_card.dart';

/// Halaman pencarian kata kunci dan filter multi-kriteria laporan.
class SearchFilterScreen extends StatefulWidget {
  const SearchFilterScreen({super.key});

  @override
  State<SearchFilterScreen> createState() => _SearchFilterScreenState();
}

class _SearchFilterScreenState extends State<SearchFilterScreen> {
  final TextEditingController _searchController = TextEditingController();

  String? _selectedCategory;
  String? _selectedSeverity;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final feedProvider = context.read<FeedProvider>();
      _searchController.text = feedProvider.searchQuery;
      setState(() {
        _selectedCategory = feedProvider.searchCategory;
        _selectedSeverity = feedProvider.searchSeverity;
        _selectedStatus = feedProvider.searchStatus;
      });
      feedProvider.searchReports(
        query: _searchController.text,
        category: _selectedCategory,
        severity: _selectedSeverity,
        status: _selectedStatus,
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _categoryLabel(String category) {
    switch (category) {
      case 'road_damage':
        return 'Jalan Rusak';
      case 'sidewalk_hazard':
        return 'Trotoar & Pejalan Kaki';
      case 'safety_facility':
        return 'Fasilitas Keselamatan';
      default:
        return category;
    }
  }

  void _applySearch() {
    final trimmed = _searchController.text.trim();
    if (_searchController.text != trimmed) {
      _searchController.text = trimmed;
      _searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: trimmed.length),
      );
    }
    context.read<FeedProvider>().searchReports(
          query: trimmed,
          category: _selectedCategory,
          severity: _selectedSeverity,
          status: _selectedStatus,
        );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _selectedCategory = null;
      _selectedSeverity = null;
      _selectedStatus = null;
    });
    context.read<FeedProvider>().resetSearchFilters();
  }

  @override
  Widget build(BuildContext context) {
    final feedProvider = context.watch<FeedProvider>();
    final hasAnyInput = _searchController.text.trim().isNotEmpty ||
        _selectedCategory != null ||
        _selectedSeverity != null ||
        _selectedStatus != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cari & Filter Laporan'),
        actions: [
          if (hasAnyInput)
            TextButton(
              onPressed: _resetFilters,
              child: const Text(
                'Reset',
                style: TextStyle(
                  color: AppColors.textOnPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterPanel(context, hasAnyInput),
          Expanded(
            child: _buildResultsBody(feedProvider, hasAnyInput),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterPanel(BuildContext context, bool hasAnyInput) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppTheme.standardPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _applySearch(),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari judul atau deskripsi laporan...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_searchController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Hapus Kata Kunci',
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                        _applySearch();
                      },
                    ),
                  IconButton(
                    tooltip: 'Terapkan Pencarian',
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.primary,
                    ),
                    onPressed: _applySearch,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Kategori', style: textTheme.bodySmall),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: AppConstants.reportCategories.map((category) {
                final selected = _selectedCategory == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_categoryLabel(category)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedCategory = selected ? null : category;
                      });
                      _applySearch();
                    },
                    selectedColor: AppColors.primary.withValues(alpha: 0.14),
                    labelStyle: textTheme.bodySmall?.copyWith(
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Text('Tingkat Keparahan', style: textTheme.bodySmall),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: AppConstants.reportSeverities.map((severity) {
                final selected = _selectedSeverity == severity;
                final color = AppColors.bySeverity(severity);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(severity),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedSeverity = selected ? null : severity;
                      });
                      _applySearch();
                    },
                    selectedColor: color.withValues(alpha: 0.14),
                    labelStyle: textTheme.bodySmall?.copyWith(
                      color: selected ? color : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    side: BorderSide(
                      color: selected ? color : AppColors.border,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Text('Status Penanganan', style: textTheme.bodySmall),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: AppConstants.reportStatuses.map((status) {
                      final selected = _selectedStatus == status;
                      final color = AppColors.byStatus(status);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(status),
                          selected: selected,
                          onSelected: (_) {
                            setState(() {
                              _selectedStatus = selected ? null : status;
                            });
                            _applySearch();
                          },
                          selectedColor: color.withValues(alpha: 0.14),
                          labelStyle: textTheme.bodySmall?.copyWith(
                            color: selected ? color : AppColors.textSecondary,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          side: BorderSide(
                            color: selected ? color : AppColors.border,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              if (hasAnyInput)
                TextButton.icon(
                  onPressed: _resetFilters,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Reset'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultsBody(FeedProvider feedProvider, bool hasAnyInput) {
    final results = feedProvider.searchResults;

    if (feedProvider.isSearching) {
      return const AppLoadingView(message: 'Mencari laporan...');
    }

    if (feedProvider.searchErrorMessage != null) {
      return AppErrorView(
        message: feedProvider.searchErrorMessage!,
        onRetry: _applySearch,
      );
    }

    if (results.isEmpty) {
      return AppEmptyView(
        title: 'Laporan Tidak Ditemukan',
        subtitle: hasAnyInput
            ? 'Tidak ada laporan yang sesuai dengan kata kunci atau filter yang dipilih.'
            : 'Belum ada laporan yang tersedia.',
        icon: Icons.search_off_rounded,
        actionLabel: hasAnyInput ? 'Reset Filter' : 'Muat Ulang',
        onAction: hasAnyInput ? _resetFilters : _applySearch,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.standardPadding),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final report = results[index];
        return ReportCard(
          report: report,
          onTap: () {
            Navigator.pushNamed(
              context,
              '/report-detail',
              arguments: report.id,
            );
          },
        );
      },
    );
  }
}
