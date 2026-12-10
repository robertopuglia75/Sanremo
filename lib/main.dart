import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'utenti/utente.dart';
import 'utenti/utenti_repository.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

Future<({String url, String anonKey})> _loadSupabaseConfig() async {
  if (_supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty) {
    return (url: _supabaseUrl, anonKey: _supabaseAnonKey);
  }

  await dotenv.load(fileName: '.env');
  final url = dotenv.env['SUPABASE_URL'];
  final anonKey = dotenv.env['SUPABASE_ANON_KEY'];
  if (url == null || anonKey == null || url.isEmpty || anonKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL e SUPABASE_ANON_KEY mancanti. '
      'In locale usa .env; in produzione passa --dart-define.',
    );
  }
  return (url: url, anonKey: anonKey);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = await _loadSupabaseConfig();
  await Supabase.initialize(
    url: config.url,
    publishableKey: config.anonKey,
  );
  runApp(const SanremoApp());
}

class SanremoApp extends StatelessWidget {
  const SanremoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sanremo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B3A6B)),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const SanremoHomePage(),
    );
  }
}

const _bannerAsset = 'assets/branding/banner_strip.png';
const _headerHeight = 80.0;

class SanremoHomePage extends StatefulWidget {
  const SanremoHomePage({super.key, this.loadUtenti});

  final Future<List<Utente>> Function()? loadUtenti;

  @override
  State<SanremoHomePage> createState() => _SanremoHomePageState();
}

class _SanremoHomePageState extends State<SanremoHomePage> {
  UtentiRepository? _repository;
  List<Utente>? _utenti;
  bool _loading = true;
  String? _error;

  UtentiRepository get _repo => _repository ??= UtentiRepository();

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final utenti = widget.loadUtenti != null
          ? await widget.loadUtenti!()
          : await _repo.elenco();
      if (!mounted) return;
      setState(() {
        _utenti = utenti;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Non riesco a leggere gli utenti.';
        _loading = false;
      });
    }
  }

  Future<void> _creaUtente() async {
    final nome = await showDialog<String>(
      context: context,
      builder: (context) => const _NameDialog(
        title: 'Nuovo utente',
        initialName: '',
      ),
    );
    if (!mounted || nome == null) return;
    try {
      await _repo.crea(nome: nome);
      if (!mounted) return;
      await _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a creare l\'utente.')),
      );
    }
  }

  Future<void> _entra(Utente utente) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => _SessionePage(utente: utente),
      ),
    );
    if (mounted) await _reload();
  }

  void _goBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sei già sulla pagina iniziale')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: _NavigationDrawer(onBack: _goBack),
      appBar: const _SanremoAppBar(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _reload, child: const Text('Riprova')),
          ],
        ),
      );
    }
    final utenti = _utenti ?? const <Utente>[];
    return GridView.builder(
      padding: const EdgeInsets.all(24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 240,
        mainAxisExtent: 230,
        crossAxisSpacing: 20,
        mainAxisSpacing: 20,
      ),
      itemCount: utenti.length + (widget.loadUtenti == null ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == utenti.length) {
          return _NuovoUtenteButton(onTap: _creaUtente);
        }
        final utente = utenti[index];
        return _UtenteButton(
          nome: utente.nome,
          imageUrl: _repo.urlDi(utente),
          amministratore: utente.amministratore,
          onTap: () => _entra(utente),
        );
      },
    );
  }
}

class _SessionePage extends StatefulWidget {
  const _SessionePage({required this.utente});

  final Utente utente;

  @override
  State<_SessionePage> createState() => _SessionePageState();
}

class _SessionePageState extends State<_SessionePage> {
  final _repository = UtentiRepository();
  final _picker = ImagePicker();
  late Utente _utente;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _utente = widget.utente;
  }

  void _goBack() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sei già sulla pagina iniziale')),
    );
  }

  Future<void> _changeName() async {
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(initialName: _utente.nome),
    );
    if (!mounted || saved == null || saved == _utente.nome) return;
    await _runSave(() async {
      final updated = await _repository.aggiornaNome(_utente, saved);
      if (!mounted) return;
      setState(() => _utente = updated);
    });
  }

  Future<void> _changeImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => const _ImageSourceSheet(),
    );
    if (!mounted || source == null) return;
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (!mounted || file == null) return;
    final bytes = await file.readAsBytes();
    final contentType = _contentType(file);
    if (contentType != 'image/jpeg' &&
        contentType != 'image/png' &&
        contentType != 'image/webp') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usa una foto JPG, PNG o WebP.')),
      );
      return;
    }
    await _runSave(() async {
      final updated = await _repository.salvaImmagine(
        utente: _utente,
        bytes: bytes,
        contentType: contentType,
      );
      if (!mounted) return;
      setState(() => _utente = updated);
    });
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Esci'),
        content: const Text('Torni alla schermata di scelta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annulla'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Esci'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    Navigator.of(context).pop();
  }

  Future<void> _runSave(Future<void> Function() action) async {
    setState(() => _saving = true);
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Non riesco a salvare il profilo.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = _repository.urlDi(_utente);
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: _NavigationDrawer(onBack: _goBack),
      endDrawer: _ProfileDrawer(
        name: _utente.nome,
        imageUrl: imageUrl,
        onChangeName: _changeName,
        onChangeImage: _changeImage,
        onSignOut: _signOut,
      ),
      appBar: _SanremoAppBar(
        actions: [
          Builder(
            builder: (context) => _ProfileButton(
              imageUrl: imageUrl,
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      body: _saving
          ? const Center(child: CircularProgressIndicator())
          : const SizedBox.expand(),
    );
  }
}

class _NavigationDrawer extends StatelessWidget {
  const _NavigationDrawer({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const _DrawerBanner(),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.arrow_back_rounded,
              label: 'Indietro',
              onTap: () {
                Navigator.pop(context);
                onBack();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDrawer extends StatelessWidget {
  const _ProfileDrawer({
    required this.name,
    required this.imageUrl,
    required this.onChangeName,
    required this.onChangeImage,
    required this.onSignOut,
  });

  final String name;
  final String? imageUrl;
  final VoidCallback onChangeName;
  final VoidCallback onChangeImage;
  final VoidCallback onSignOut;

  void _closeThen(BuildContext context, VoidCallback action) {
    Navigator.pop(context);
    action();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Drawer(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(left: Radius.circular(24)),
      ),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
              child: Column(
                children: [
                  _UtenteAvatar(imageUrl: imageUrl, radius: 36),
                  const SizedBox(height: 12),
                  Text(name, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Profilo',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.badge_outlined,
              label: 'Cambia nome',
              onTap: () => _closeThen(context, onChangeName),
            ),
            _DrawerAction(
              icon: Icons.photo_camera_outlined,
              label: 'Cambia immagine',
              onTap: () => _closeThen(context, onChangeImage),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            const SizedBox(height: 8),
            _DrawerAction(
              icon: Icons.logout_rounded,
              label: 'Esci',
              destructive: true,
              onTap: () => _closeThen(context, onSignOut),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerBanner extends StatelessWidget {
  const _DrawerBanner();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 132,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Image(
            image: AssetImage(_bannerAsset),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            excludeFromSemantics: true,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0x00000000), Colors.white],
                stops: [0, 0.42, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerAction extends StatelessWidget {
  const _DrawerAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = destructive ? scheme.error : scheme.primary;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(label, style: TextStyle(color: destructive ? color : null)),
      onTap: onTap,
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initialName, this.title = 'Cambia nome'});

  final String initialName;
  final String title;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = 'Scrivi un nome');
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _save(),
        decoration: InputDecoration(
          labelText: 'Nome',
          hintText: 'Come vuoi comparire',
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annulla'),
        ),
        FilledButton(onPressed: _save, child: const Text('Salva')),
      ],
    );
  }
}

class _SanremoAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _SanremoAppBar({this.actions});

  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(_headerHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: _headerHeight,
      automaticallyImplyLeading: true,
      centerTitle: true,
      titleSpacing: 0,
      title: const _BannerTitle(),
      actions: actions,
    );
  }
}

class _BannerTitle extends StatelessWidget {
  const _BannerTitle();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 2, bottom: 6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Image(
          image: AssetImage(_bannerAsset),
          height: 72,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _ProfileButton extends StatelessWidget {
  const _ProfileButton({required this.imageUrl, required this.onPressed});

  final String? imageUrl;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 6),
      child: IconButton(
        tooltip: 'Profilo',
        onPressed: onPressed,
        style: IconButton.styleFrom(
          padding: EdgeInsets.zero,
          minimumSize: const Size(48, 48),
          fixedSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: _UtenteAvatar(imageUrl: imageUrl, radius: 24),
      ),
    );
  }
}

class _UtenteAvatar extends StatelessWidget {
  const _UtenteAvatar({required this.imageUrl, required this.radius});

  final String? imageUrl;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return CircleAvatar(
      radius: radius,
      backgroundColor: primary,
      backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl!),
      child: imageUrl == null
          ? Icon(Icons.person, color: Colors.white, size: radius)
          : null,
    );
  }
}

class _UtenteButton extends StatelessWidget {
  const _UtenteButton({
    required this.nome,
    required this.imageUrl,
    required this.amministratore,
    required this.onTap,
  });

  final String nome;
  final String? imageUrl;
  final bool amministratore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: const Color(0xFFF7F8FB),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _UtenteAvatar(imageUrl: imageUrl, radius: 52),
              const SizedBox(height: 14),
              Text(
                nome,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              if (amministratore)
                Text(
                  'Amministratore',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NuovoUtenteButton extends StatelessWidget {
  const _NuovoUtenteButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_add_alt_1, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 14),
            Text('Nuovo utente', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}

class _ImageSourceSheet extends StatelessWidget {
  const _ImageSourceSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Scatta una foto'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Scegli dalla galleria'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    );
  }
}

String _contentType(XFile file) {
  final mime = file.mimeType;
  if (mime == 'image/jpeg' || mime == 'image/png' || mime == 'image/webp') {
    return mime!;
  }
  final name = file.name.toLowerCase();
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
  return mime ?? 'application/octet-stream';
}
