import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/items.dart';
import '../services/database_service.dart';
import '../widgets/item_photo.dart';
import 'add_item_screen.dart';

class DetailScreen extends StatefulWidget {
  final Item item;

  const DetailScreen({super.key, required this.item});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final DatabaseService _databaseService = DatabaseService();
  late Item _currentItem;
  bool _isUpdating = false;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _currentItem = widget.item;
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour24 = local.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day • $hour12:$minute $period';
  }

  Future<void> _copyContact() async {
    await Clipboard.setData(ClipboardData(text: _currentItem.contact));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact copied to clipboard')),
    );
  }

  void _openFullScreenPhoto(String imageUrl) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: ItemPhoto(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 16,
              right: 16,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(dialogContext),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditScreen() async {
    final isBusy = _isUpdating || _isDeleting;
    if (isBusy) return;

    final updated = await Navigator.push<Item?>(
      context,
      MaterialPageRoute(
        builder: (_) => AddItemScreen(existingItem: _currentItem),
      ),
    );

    if (!mounted) return;
    if (updated != null) {
      setState(() => _currentItem = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post updated')),
      );
    }
  }

  Future<void> _handleClaimAction() async {
    if (_isUpdating || _isDeleting) return;

    if (!_currentItem.isClaimed) {
      final claimerController = TextEditingController();
      final formKey = GlobalKey<FormState>();

      final claimerName = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirm Item Claim'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter the claimant\'s name, student ID, or campus office to record this handover:',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: claimerController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Claimed by (Name / ID / Office)',
                  ),
                  validator: (val) => (val == null || val.trim().isEmpty)
                      ? 'Please enter claimant details'
                      : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, claimerController.text.trim());
                }
              },
              child: const Text('Confirm Claim'),
            ),
          ],
        ),
      );

      WidgetsBinding.instance.addPostFrameCallback((_) {
        claimerController.dispose();
      });

      if (claimerName == null || claimerName.isEmpty || !mounted) return;

      setState(() => _isUpdating = true);
      try {
        await _databaseService.markAsClaimed(
          _currentItem,
          claimedBy: claimerName,
        );
        if (!mounted) return;
        setState(() {
          _currentItem = _currentItem.copyWith(
            isClaimed: true,
            claimedBy: claimerName,
            claimedAt: DateTime.now(),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item moved to Claimed Items History')),
        );
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    } else {
      final shouldRestore = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Move Back to Active Board?'),
          content: const Text(
            'This will mark the item as unclaimed and return it to the home screen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Mark Unclaimed'),
            ),
          ],
        ),
      );

      if (shouldRestore != true || !mounted) return;

      setState(() => _isUpdating = true);
      try {
        await _databaseService.markAsUnclaimed(_currentItem);
        if (!mounted) return;
        setState(() {
          _currentItem = _currentItem.copyWith(
            isClaimed: false,
            clearClaimedBy: true,
            clearClaimedAt: true,
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item marked as unclaimed')),
        );
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _confirmAndDelete() async {
    if (_isUpdating || _isDeleting) return;

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Post?'),
        content: Text(
          'Remove "${_currentItem.title}" permanently? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _databaseService.deleteItem(_currentItem);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post deleted')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete post: $e')),
      );
      setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasPhoto =
        _currentItem.imageUrl != null && _currentItem.imageUrl!.trim().isNotEmpty;
    final isBusy = _isUpdating || _isDeleting;

    return Scaffold(
      appBar: AppBar(
        title: Text(_currentItem.title),
        actions: [
          IconButton(
            tooltip: 'Edit Post',
            icon: const Icon(Icons.edit),
            onPressed: isBusy ? null : _openEditScreen,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasPhoto) ...[
              GestureDetector(
                onTap: () => _openFullScreenPhoto(_currentItem.imageUrl!),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      ItemPhoto(
                        imageUrl: _currentItem.imageUrl,
                        height: 250,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                      Container(
                        margin: const EdgeInsets.all(10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text(
                              'View',
                              style: TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
            Text(
              _currentItem.title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(_currentItem.status)),
                Chip(label: Text(_currentItem.category)),
                Chip(
                  label: Text(_currentItem.isClaimed ? 'Claimed' : 'Unclaimed'),
                ),
              ],
            ),
            if (_currentItem.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: Icon(Icons.notes_outlined, color: scheme.primary),
                  title: const Text('Details'),
                  subtitle: Text(_currentItem.description),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.location_on_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text('Location'),
                    subtitle: Text(_currentItem.location),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      Icons.contact_phone_outlined,
                      color: scheme.primary,
                    ),
                    title: const Text('Contact'),
                    subtitle: Text(_currentItem.contact),
                    trailing: IconButton(
                      tooltip: 'Copy Contact',
                      icon: const Icon(Icons.copy_outlined),
                      onPressed: _copyContact,
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.schedule, color: scheme.primary),
                    title: const Text('Posted'),
                    subtitle: Text(_formatDateTime(_currentItem.createdAt)),
                  ),
                ],
              ),
            ),
            if (_currentItem.isClaimed &&
                (_currentItem.claimedBy != null &&
                    _currentItem.claimedBy!.isNotEmpty)) ...[
              const SizedBox(height: 16),
              Card(
                color: Colors.green.shade50,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.green.shade300),
                ),
                child: ListTile(
                  leading: Icon(Icons.verified_user, color: Colors.green.shade800),
                  title: Text(
                    'Claimed by ${_currentItem.claimedBy}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade900,
                    ),
                  ),
                  subtitle: _currentItem.claimedAt != null
                      ? Text('Handed over: ${_formatDateTime(_currentItem.claimedAt!)}')
                      : null,
                ),
              ),
            ],
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton.icon(
                onPressed: isBusy ? null : _handleClaimAction,
                icon: Icon(
                  _currentItem.isClaimed
                      ? Icons.undo
                      : Icons.check_circle_outline,
                ),
                label: Text(
                  _currentItem.isClaimed
                      ? 'Mark as Unclaimed'
                      : 'Mark as Claimed',
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.5)),
                ),
                onPressed: isBusy ? null : _confirmAndDelete,
                icon: _isDeleting
                    ? SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.error,
                        ),
                      )
                    : const Icon(Icons.delete_outline),
                label: Text(_isDeleting ? 'Deleting...' : 'Delete Post'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}