import 'dart:async';
import 'package:flutter/material.dart';
import '../data/product_repository.dart';
import '../data/form_draft.dart';
import '../design/taze_icons.dart';
import '../design/taze_theme.dart';
import '../widgets/draft_status.dart';
import '../domain/product.dart';
import '../domain/receipt.dart';
import '../domain/shelf_life_profile.dart';
import '../services/receipt_scanner.dart';
import 'product_form.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({
    super.key,
    required this.scanner,
    required this.onSave,
    this.initialText,
    this.initialLocation = 'Buzdolabı',
    this.repository,
    this.canSave,
  });
  final ReceiptScanner scanner;
  final Future<void> Function(List<Product>) onSave;
  final String? initialText;
  final String initialLocation;
  final ProductRepository? repository;
  final bool Function()? canSave;
  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with WidgetsBindingObserver {
  late final TextEditingController text;
  List<ReceiptItem>? items;
  final Map<int, Product> reviewed = {};
  final Set<int> excluded = {};
  bool busy = false, saving = false, done = false;
  String? error;
  FormDraft? draft;
  bool draftReady = false;
  void saveDraft() {
    if (!draftReady || done || saving) return;
    draft?.schedule({
      'text': text.text,
      'items': items
          ?.map((i) => {'name': i.name, 'quantity': i.quantity})
          .toList(),
      'reviewed': {
        for (final entry in reviewed.entries)
          '${entry.key}': entry.value.toMap(),
      },
      'excluded': excluded.toList(),
    });
  }

  Future<void> restoreDraft() async {
    try {
      final saved = await draft?.read();
      if (!mounted) return;
      if (saved != null) {
        final restore = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Fiş taslağına devam edelim mi?'),
            content: const Text(
              'Fiş metni ve kontrol ettiğin ürünler bu cihazda saklandı.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Yeni başla'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Taslağı yükle'),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (restore == null) {
          setState(() => done = true);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) Navigator.pop(context);
          });
          return;
        }
        if (restore) {
          final rows = saved['items'] as List?;
          final restored = <int, Product>{};
          for (final entry in (saved['reviewed'] as Map? ?? {}).entries) {
            restored[int.parse(entry.key as String)] = Product.fromMap(
              Map<String, Object?>.from(entry.value as Map),
            );
          }
          setState(() {
            text.text = saved['text'] as String? ?? '';
            items = rows
                ?.map(
                  (r) => ReceiptItem(
                    r['name'] as String,
                    quantity: r['quantity'] as String,
                  ),
                )
                .toList();
            reviewed.addAll(restored);
            excluded.addAll((saved['excluded'] as List? ?? []).cast<int>());
          });
        } else {
          await draft?.reset();
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Fiş taslağı okunamadı. Yeni bir fiş girebilirsin.',
        );
      }
    } finally {
      if (mounted) draftReady = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && draft != null) {
      unawaited(draft!.flush());
    }
  }

  @override
  void initState() {
    super.initState();
    text = TextEditingController(text: widget.initialText);
    WidgetsBinding.instance.addObserver(this);
    if (widget.repository != null) {
      draft = FormDraft(widget.repository!, 'draft:receipt');
      text.addListener(saveDraft);
      WidgetsBinding.instance.addPostFrameCallback((_) => restoreDraft());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    draft?.dispose();
    text.dispose();
    super.dispose();
  }

  Future<void> scan(ReceiptSource source) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await widget.scanner.scan(source);
      if (!mounted) return;
      if (result != null) {
        text.text = result;
        if (result.trim().isEmpty) {
          error =
              'Yazı okunamadı. Fişi aydınlık bir yerde, düz tutarak tekrar dene veya metni gir.';
        }
      }
    } catch (_) {
      if (mounted) {
        error =
            'Fotoğraf okunamadı. Kamera/galeri iznini kontrol et, tekrar dene veya metni elle gir.';
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void prepare() {
    final parsed = parseReceipt(text.text);
    setState(() {
      if (parsed.isEmpty) {
        error = 'Ürün satırı bulunamadı. Her satıra bir ürün adı yazabilirsin.';
      } else {
        items = parsed;
        for (var i = 0; i < parsed.length; i++) {
          reviewed[i] = suggested(parsed[i]);
        }
        error = null;
      }
    });
    saveDraft();
  }

  Product suggested(ReceiptItem item) {
    final profile = ShelfLifeProfile.suggest(
      item.name,
      widget.initialLocation,
      null,
    );
    final now = calendarDay(DateTime.now());
    return Product(
      id: newMutationId(),
      name: item.name,
      quantity: item.quantity,
      location: widget.initialLocation,
      purchasedAt: now,
      expiresAt: profile == null ? null : addCalendarDays(now, profile.days),
      expirySource: profile == null ? 'unknown' : 'estimated',
      shelfLifeProfileId: profile?.id,
    );
  }

  /// Moves an item to another storage place. Automatic estimates follow the
  /// new place; a date the user typed from the package is kept.
  void setLocation(int index, String location) {
    final current = reviewed[index] ?? suggested(items![index]);
    if (current.location == location) return;
    final keepDate = current.expirySource == 'label';
    final profile = keepDate
        ? null
        : ShelfLifeProfile.suggest(current.name, location, null);
    final base = calendarDay(current.purchasedAt);
    setState(() {
      reviewed[index] = Product(
        id: current.id,
        name: current.name,
        quantity: current.quantity,
        location: location,
        purchasedAt: current.purchasedAt,
        expiresAt: keepDate
            ? current.expiresAt
            : profile == null
            ? null
            : addCalendarDays(base, profile.days),
        expirySource: keepDate
            ? current.expirySource
            : profile == null
            ? 'unknown'
            : 'estimated',
        shelfLifeProfileId: keepDate ? current.shelfLifeProfileId : profile?.id,
        openedAt: current.openedAt,
        afterOpeningDays: current.afterOpeningDays,
        openingProfileId: current.openingProfileId,
        coldStorageConfirmed: current.coldStorageConfirmed,
        status: current.status,
      );
    });
    saveDraft();
  }

  Future<void> review(int index) async {
    final item = items![index];
    final product = await Navigator.push<Product>(
      context,
      MaterialPageRoute(
        builder: (_) => ProductForm(
          product: reviewed[index],
          initialName: item.name,
          initialQuantity: item.quantity,
          initialLocation: widget.initialLocation,
        ),
      ),
    );
    if (product != null && mounted) {
      setState(() => reviewed[index] = product);
      saveDraft();
    }
  }

  Future<void> save() async {
    if (widget.canSave?.call() == false) {
      setState(
        () => error =
            'Hesap değişti. Bu fiş önceki hesabın taslağı olarak korunuyor.',
      );
      return;
    }
    final selected = [
      for (var i = 0; i < items!.length; i++)
        if (!excluded.contains(i)) i,
    ];
    if (selected.isEmpty) {
      return;
    }
    for (final i in selected) {
      reviewed.putIfAbsent(i, () => suggested(items![i]));
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.onSave([for (final i in selected) reviewed[i]!]);
      await draft?.clear();
      if (!mounted) return;
      setState(() {
        done = true;
        saving = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error =
              'Ürünler kaydedilemedi. Kontrol ettiğin bilgiler duruyor; tekrar dene.';
        });
      }
    }
  }

  Future<void> leave() async {
    if (saving || busy) return;
    if (draft != null) {
      saveDraft();
      await draft!.flush();
      if (!mounted) return;
      if (draft!.value == DraftStatus.failed) {
        setState(
          () => error =
              'Taslak saklanamadı. Bilgilerini kaybetmemek için ekranda kalıyorsun; tekrar dene.',
        );
        return;
      }
      setState(() => done = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return;
    }
    if (text.text.trim().isEmpty && reviewed.isEmpty) {
      setState(() => done = true);
    } else {
      final discard = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Fişten çıkılsın mı?'),
          content: const Text(
            'Kaydedilmemiş fiş bilgileri silinecek. Stoktaki ürünlerin korunur.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Devam et'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Çık'),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) return;
      setState(() => done = true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = items;
    final selected = list == null ? 0 : list.length - excluded.length;
    final locked = busy || saving;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: done,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            list == null ? 'Fişten ürün ekle' : 'Ürünleri kontrol et',
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TazeSpace.xl,
              TazeSpace.md,
              TazeSpace.xl,
              TazeSpace.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (draft != null) DraftStatusLabel(draft: draft!),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TazeSpace.md),
                    child: Text(error!, style: TextStyle(color: scheme.error)),
                  ),
                if (locked)
                  const Padding(
                    padding: EdgeInsets.only(bottom: TazeSpace.md),
                    child: LinearProgressIndicator(),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: locked
                        ? null
                        : list == null
                        ? prepare
                        : selected > 0
                        ? save
                        : null,
                    icon: Icon(
                      list == null
                          ? Icons.playlist_add_check_rounded
                          : Icons.check_rounded,
                    ),
                    label: Text(
                      list == null
                          ? 'Ürün listesini hazırla'
                          : '$selected ürünü stoka ekle',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  TazeSpace.page,
                  TazeSpace.xl,
                  TazeSpace.page,
                  TazeSpace.xl,
                ),
                children: [
                  Text(
                    list == null
                        ? 'Bir fiş, düzenli bir mutfak.'
                        : '${list.length} ürün bulundu',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    list == null
                        ? 'Fişi düz bir zeminde ve iyi ışıkta çek. Metni cihazında okuyup kontrolüne sunacağız.'
                        : 'Ürün olmayan satırların işaretini kaldır ve saklama yerini seç. Fişte son tüketim tarihi yazmaz; gösterilen tarihler tahmindir.',
                  ),
                  SizedBox(height: list == null ? 24 : TazeSpace.lg),
                  if (list == null) ...[
                    FilledButton.tonalIcon(
                      onPressed: locked
                          ? null
                          : () => scan(ReceiptSource.camera),
                      icon: const Icon(Icons.document_scanner_outlined),
                      label: const Text('Kamerayla fişi tara'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: locked
                          ? null
                          : () => scan(ReceiptSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeriden fiş seç'),
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: text,
                      enabled: !locked,
                      minLines: 7,
                      maxLines: 14,
                      decoration: const InputDecoration(
                        labelText: 'Fiş metni',
                        alignLabelWithHint: true,
                        hintText:
                            'Okunan metin burada görünecek.\nİstersen her satıra bir ürün yaz.',
                        helperText: 'Hatalı satırları burada düzeltebilirsin.',
                        helperMaxLines: 2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Fiş fotoğrafı ve metni sunucumuza gönderilmez. Ürünler yalnızca sen onayladığında kaydedilir.',
                    ),
                  ] else ...[
                    _ReviewList(
                      items: list,
                      reviewed: reviewed,
                      excluded: excluded,
                      locked: locked,
                      onToggle: (i, include) => setState(() {
                        if (include) {
                          excluded.remove(i);
                        } else {
                          excluded.add(i);
                        }
                        saveDraft();
                      }),
                      onLocation: setLocation,
                      onEdit: review,
                    ),
                    const SizedBox(height: TazeSpace.sm),
                    TextButton(
                      onPressed: locked
                          ? null
                          : () async {
                              final reset = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Metne geri dönülsün mü?'),
                                  content: const Text(
                                    'Ürünler için yaptığın düzenlemeler sıfırlanır. Fiş metni korunur.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Vazgeç'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Metne dön'),
                                    ),
                                  ],
                                ),
                              );
                              if (reset == true && mounted) {
                                setState(() {
                                  items = null;
                                  reviewed.clear();
                                  excluded.clear();
                                  error = null;
                                });
                                saveDraft();
                              }
                            },
                      child: const Text('Fiş metnini yeniden düzenle'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _places = ['Buzdolabı', 'Kiler', 'Dondurucu'];

/// Compact review list: one row per receipt line with include toggle,
/// storage choice and an edit shortcut.
class _ReviewList extends StatelessWidget {
  const _ReviewList({
    required this.items,
    required this.reviewed,
    required this.excluded,
    required this.locked,
    required this.onToggle,
    required this.onLocation,
    required this.onEdit,
  });
  final List<ReceiptItem> items;
  final Map<int, Product> reviewed;
  final Set<int> excluded;
  final bool locked;
  final void Function(int, bool) onToggle;
  final void Function(int, String) onLocation;
  final void Function(int) onEdit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(TazeRadius.md),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TazeRadius.md),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
              _ReviewRow(
                name: reviewed[i]?.name ?? items[i].name,
                product: reviewed[i],
                quantity: reviewed[i]?.quantity ?? items[i].quantity,
                included: !excluded.contains(i),
                locked: locked,
                onToggle: (v) => onToggle(i, v),
                onLocation: (l) => onLocation(i, l),
                onEdit: () => onEdit(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.name,
    required this.product,
    required this.quantity,
    required this.included,
    required this.locked,
    required this.onToggle,
    required this.onLocation,
    required this.onEdit,
  });
  final String name, quantity;
  final Product? product;
  final bool included, locked;
  final ValueChanged<bool> onToggle;
  final ValueChanged<String> onLocation;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = scheme.onSurfaceVariant;
    final p = product;
    final dateText = p?.expiresAt == null
        ? 'Tarih yok'
        : '${p!.usesPurchaseEstimate ? 'Tahmini ' : 'SKT '}${displayDate(p.expiresAt)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TazeSpace.xs,
        TazeSpace.xs,
        TazeSpace.xs,
        TazeSpace.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Checkbox(
                value: included,
                onChanged: locked ? null : (v) => onToggle(v ?? false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: included ? null : muted,
                        decoration: included
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      included ? '$quantity · $dateText' : 'Eklenmeyecek',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if (included)
                IconButton(
                  tooltip: 'Bilgileri düzenle',
                  onPressed: locked ? null : onEdit,
                  icon: Icon(Icons.edit_outlined, size: 20, color: muted),
                ),
            ],
          ),
          if (included)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TazeSpace.md,
                TazeSpace.xs,
                TazeSpace.md,
                0,
              ),
              child: _PlacePicker(
                value: p?.location ?? 'Buzdolabı',
                enabled: !locked,
                onChanged: onLocation,
              ),
            ),
        ],
      ),
    );
  }
}

/// Three-way storage switch: Buzdolabı / Kiler / Dondurucu.
class _PlacePicker extends StatelessWidget {
  const _PlacePicker({
    required this.value,
    required this.enabled,
    required this.onChanged,
  });
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (final place in _places)
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                right: place == _places.last ? 0 : TazeSpace.sm,
              ),
              child: _PlaceChip(
                style: StorageStyle.of(place),
                selected: place == value,
                enabled: enabled,
                outline: scheme.outlineVariant,
                onTap: () => onChanged(place),
              ),
            ),
          ),
      ],
    );
  }
}

class _PlaceChip extends StatelessWidget {
  const _PlaceChip({
    required this.style,
    required this.selected,
    required this.enabled,
    required this.outline,
    required this.onTap,
  });
  final StorageStyle style;
  final bool selected, enabled;
  final Color outline;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected
        ? style.foreground(context)
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      label: '${style.name} olarak sakla',
      excludeSemantics: true,
      child: Material(
        color: selected ? style.background(context) : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TazeRadius.sm),
          side: BorderSide(
            color: selected ? style.foreground(context) : outline,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TazeRadius.sm),
          onTap: enabled && !selected ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TazeSpace.xs),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TazeIconView(style.icon, size: 18, color: fg),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      style.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
