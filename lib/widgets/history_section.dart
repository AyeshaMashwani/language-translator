import 'package:flutter/material.dart';

import '../models/app_language.dart';
import '../theme/glass_style.dart';
import 'glass_card.dart';

/// History card: search, favorites filter, swipe / button delete, clear all.
class HistorySection extends StatefulWidget {
  const HistorySection({
    super.key,
    required this.history,
    required this.onReuse,
    required this.onToggleFavorite,
    required this.onDelete,
    required this.onClearAll,
    required this.onCopy,
  });

  final List<Map<String, dynamic>> history;
  final ValueChanged<Map<String, dynamic>> onReuse;
  final ValueChanged<Map<String, dynamic>> onToggleFavorite;
  final ValueChanged<Map<String, dynamic>> onDelete;
  final VoidCallback onClearAll;
  final ValueChanged<String> onCopy;

  @override
  State<HistorySection> createState() => _HistorySectionState();
}

class _HistorySectionState extends State<HistorySection> {
  final TextEditingController _search = TextEditingController();
  bool _favoritesOnly = false;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _visible {
    final String q = _query.trim().toLowerCase();
    return widget.history.where((h) {
      if (_favoritesOnly && h['favorite'] != true) return false;
      if (q.isEmpty) return true;
      return (h['input'] ?? '').toString().toLowerCase().contains(q) ||
          (h['output'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
  }

  String _badge(dynamic code) {
    final language = AppLanguage.fromCode(code?.toString());
    if (language != null) return language.badge;
    final text = (code ?? '').toString();
    return text.length >= 2 ? text.substring(0, 2).toUpperCase() : text;
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: true,
            title: Row(
              children: [
                Icon(
                  Icons.history_rounded,
                  color: GlassStyle.muted(context),
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'History',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            children: [
              if (widget.history.isNotEmpty) _controls(),
              if (visible.isEmpty)
                _emptyState()
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: visible.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 4),
                  itemBuilder: (context, index) => _tile(visible[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search history',
                isDense: true,
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('Favorites'),
            avatar: const Icon(Icons.favorite_rounded, size: 16),
            selected: _favoritesOnly,
            onSelected: (value) => setState(() => _favoritesOnly = value),
          ),
          IconButton(
            tooltip: 'Clear history',
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: widget.onClearAll,
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    final bool noHistory = widget.history.isEmpty;
    final String title;
    final String subtitle;
    if (noHistory) {
      title = 'No translations yet';
      subtitle = 'Start translating to build your history';
    } else if (_favoritesOnly && _query.trim().isEmpty) {
      title = 'No favorites yet';
      subtitle = 'Tap the heart on a translation to save it here';
    } else {
      title = 'No matches found';
      subtitle = 'Try a different search';
    }
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.translate_rounded,
              size: 56,
              color: GlassStyle.faint(context),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                color: GlassStyle.muted(context),
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(color: GlassStyle.faint(context), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(Map<String, dynamic> h) {
    final bool isFavorite = h['favorite'] == true;
    return Dismissible(
      key: ObjectKey(h),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFB85C50).withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      onDismissed: (_) => widget.onDelete(h),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: GlassStyle.tileGradient(context),
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: GlassStyle.tileBorder(context)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          title: Text(
            (h['input'] ?? '').toString(),
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              (h['output'] ?? '').toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: GlassStyle.muted(context), fontSize: 14),
            ),
          ),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7FB069), Color(0xFF9DC88D)],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: GlassStyle.accent.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: Text(
                _badge(h['to']),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          onTap: () => widget.onReuse(h),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: isFavorite ? 'Remove favorite' : 'Add to favorites',
                icon: Icon(
                  isFavorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: isFavorite
                      ? const Color(0xFFE8A87C)
                      : GlassStyle.muted(context),
                ),
                onPressed: () => widget.onToggleFavorite(h),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Copy translation',
                icon: const Icon(
                  Icons.content_copy_rounded,
                  color: GlassStyle.accent,
                ),
                onPressed: () => widget.onCopy((h['output'] ?? '').toString()),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Delete',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: GlassStyle.muted(context),
                ),
                onPressed: () => widget.onDelete(h),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
