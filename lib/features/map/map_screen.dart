import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/riova_header.dart';
import '../../data/models/app_content.dart';
import '../../data/models/place.dart';
import '../../viewmodels/explorer_view_model.dart';
import '../../viewmodels/sensor_view_model.dart';
import 'widgets/adventure_route.dart';
import 'widgets/map_filters.dart';
import 'widgets/place_card.dart';
import 'widgets/place_marker.dart';
import 'widgets/semaforo_panel.dart';
import '../../viewmodels/content_view_model.dart';
import '../../viewmodels/map_view_model.dart';
import '../../data/models/river_reading.dart';

/// Pantalla "Mapa de aventura": mapa real (teselas de OpenStreetMap) con los
/// ríos Malacatos y Zamora, sectores, semáforo fluvial y ubicación real.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key, this.focusPlaceId});

  final String? focusPlaceId;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen>
    with TickerProviderStateMixin {
  static const _nodeSize = 48.0;
  static const _compactNodeSize = 34.0;

  /// Por debajo de este zoom los marcadores se compactan (sin etiqueta)
  /// para que no se amontonen al ver todo el valle.
  static const _labelZoom = 13.8;
  static const _maxZoom = 18.0;

  final _map = MapController();
  late final AnimationController _camera = AnimationController(
    vsync: this,
    duration: AppMotion.slow,
  )..addListener(_onCameraTick);
  Animation<double>? _camCurve;
  LatLngTween? _centerTween;
  Tween<double>? _zoomTween;

  bool _ready = false;
  bool _compact = false;

  /// `true` cuando el usuario ya movió el mapa o se enfocó un lugar: a
  /// partir de ahí no se vuelve a encuadrar automáticamente.
  bool _userMoved = false;
  Size? _framedFor;

  CameraFit get _startFit => CameraFit.coordinates(
    coordinates: [for (final p in _content.placesInZone(Zone.sur)) p.position],
    padding: const EdgeInsets.fromLTRB(56, 110, 72, 56),
    maxZoom: 15.5,
  );

  // El estado del mapa (filtros, selección, ubicación) vive en
  // [MapViewModel]; aquí solo queda la cámara, que es de la vista.
  AppContent get _content => ref.read(catalogProvider);
  MapViewModel get _vm => ref.read(mapViewModelProvider.notifier);
  MapState get _s => ref.read(mapViewModelProvider);
  bool get _routeView => _s.routeView;
  bool get _semaforoOpen => _s.semaforoOpen;
  River? get _river => _s.river;
  Zone? get _zone => _s.zone;
  String? get _selectedId => _s.selectedId;
  LatLng? get _me => _s.me;
  bool get _locating => _s.locating;
  bool _centerOnMeWhenReady = false;

  @override
  void initState() {
    super.initState();
    final focus = widget.focusPlaceId;
    if (focus != null) Future.microtask(() => _vm.select(focus));
  }

  @override
  void didUpdateWidget(MapScreen old) {
    super.didUpdateWidget(old);
    final focus = widget.focusPlaceId;
    if (focus != null && focus != old.focusPlaceId) {
      final place = _content.placeById(focus);
      if (place != null) _select(place);
    }
  }

  @override
  void dispose() {
    _camera.dispose();
    _map.dispose();
    super.dispose();
  }

  // ───────────── Cámara animada ─────────────

  void _onCameraTick() {
    final t = _camCurve?.value ?? 0;
    if (_centerTween == null || _zoomTween == null) return;
    _map.move(_centerTween!.transform(t), _zoomTween!.transform(t));
  }

  void _animateTo(LatLng center, double zoom) {
    if (!_ready) return;
    _userMoved = true;
    final cam = _map.camera;
    if (AppMotion.reduced(context)) {
      _map.move(center, zoom);
      return;
    }
    _centerTween = LatLngTween(begin: cam.center, end: center);
    _zoomTween = Tween(begin: cam.zoom, end: zoom);
    _camCurve = CurvedAnimation(parent: _camera, curve: AppMotion.easeInOut);
    _camera.forward(from: 0);
  }

  void _fit(List<LatLng> points, {double maxZoom = 16}) {
    if (!_ready || points.isEmpty) return;
    final fitted = CameraFit.coordinates(
      coordinates: points,
      padding: EdgeInsets.fromLTRB(48, 90, 48, _selectedId == null ? 48 : 280),
      maxZoom: maxZoom,
    ).fit(_map.camera);
    _animateTo(fitted.center, fitted.zoom);
  }

  /// Centra el lugar dejando sitio para la tarjeta inferior.
  void _focus(Place p) {
    if (!_ready) return;
    final zoom = math.max(_map.camera.zoom, 15.0);
    // Desplaza el centro ~110 px hacia el sur para que el marcador quede
    // por encima de la tarjeta.
    final degPerPx = 360 / (256 * math.pow(2, zoom));
    _animateTo(
      LatLng(p.position.latitude - 110 * degPerPx, p.position.longitude),
      zoom,
    );
  }

  // ───────────── Acciones (delegadas al ViewModel) ─────────────

  List<Place> get _visible => _vm.visible;

  void _select(Place p) {
    _vm.select(p.id);
    if (!_routeView) _focus(p);
  }

  /// Cierra la tarjeta y aleja el mapa para volver a ver todos los sectores.
  void _deselect() {
    if (_selectedId == null) return;
    _vm.select(null);
    if (!_routeView) _fit(_visible.map((p) => p.position).toList());
  }

  void _setZone(Zone? z) {
    _vm.setZone(z);
    if (!_routeView) _fit(_visible.map((p) => p.position).toList());
  }

  void _setRiver(River? r) {
    _vm.setRiver(r);
    if (!_routeView) _fit(_visible.map((p) => p.position).toList());
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _locate() async {
    try {
      final me = await _vm.locate();
      if (me == null || !mounted) return;
      if (_routeView || !_ready) {
        // El mapa aún no existe: se centrará en onMapReady.
        _vm.setRouteView(false);
        _centerOnMeWhenReady = true;
      } else {
        _animateTo(me, 16);
      }
    } on LocationException catch (e) {
      _snack(switch (e.reason) {
        LocationFailure.serviceOff =>
          'Activa la ubicación del teléfono para verte en el mapa.',
        LocationFailure.denied =>
          'Sin permiso de ubicación. Puedes activarlo en Ajustes.',
        LocationFailure.timeout =>
          'No pudimos encontrar tu ubicación. Intenta al aire libre.',
        LocationFailure.failed => 'No pudimos obtener tu ubicación.',
      });
    }
  }

  // ───────────── UI ─────────────

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final content = ref.watch(catalogProvider);
    ref.watch(mapViewModelProvider); // filtros, selección y ubicación
    final explorer = ref.watch(explorerStateProvider);
    // La pestaña Mapa sigue montada aunque se cambie de pestaña: solo se
    // piden lecturas mientras está visible (TickerMode activo).
    final readings = TickerMode.valuesOf(context).enabled
        ? ref.watch(sensorNetworkProvider)
        : const <String, RiverReading>{};
    final visited = explorer.progress.visited.length;
    final selected = _selectedId == null
        ? null
        : content.placeById(_selectedId!);

    // Todos los sectores están abiertos; escanear su tótem lo marca visitado.
    PlaceState stateOf(Place p) => explorer.progress.visited.contains(p.id)
        ? PlaceState.visited
        : PlaceState.available;
    RiverStatus? statusOf(Place p) => readings[p.id]?.status;
    // Siguiente parada recomendada: el primer sector sin visitar en orden.
    final nextId = content.places
        .where((p) => !explorer.progress.visited.contains(p.id))
        .firstOrNull
        ?.id;
    String? calloutOf(Place p) => p.id != nextId
        ? null
        : visited == 0
        ? '¡Empieza aquí!'
        : '¡Siguiente!';

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          SizedBox(
            height: 60,
            child: Row(
              children: [
                const SizedBox(width: 16),
                const RiovaLogo(section: 'Mapa'),
                const Spacer(),
                const GotitasBadge(),
                const SizedBox(width: 6),
                const ProfileButton(),
                const SizedBox(width: 10),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: AppCard(
              ledgeColor: AppColors.cyanSoft,
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
              child: Row(
                children: [
                  const IconBubble(icon: Icons.map_outlined, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Valle de Loja',
                          style: t.titleMedium?.copyWith(height: 1.1),
                        ),
                        const SizedBox(height: 5),
                        ProgressBar(
                          value: visited / content.places.length,
                          height: 10,
                          colors: [AppColors.cyan, AppColors.blue],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$visited de ${content.places.length} lugares explorados',
                          style: t.labelSmall?.copyWith(
                            color: AppColors.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: RiverFilter(value: _river, onChanged: _setRiver),
          ),
          const SizedBox(height: 8),
          ZoneChips(value: _zone, onChanged: _setZone),
          const SizedBox(height: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.medium),
                      child: _routeView
                          ? AdventureRoute(
                              key: const ValueKey('route'),
                              places: content.places,
                              confluence: content.riverMap.confluence,
                              stateOf: stateOf,
                              statusOf: statusOf,
                              calloutOf: calloutOf,
                              selectedId: _selectedId,
                              onSelect: _select,
                              river: _river,
                              zone: _zone,
                              bottomInset: selected == null ? 24 : 300,
                            )
                          : _buildMap(stateOf, statusOf, calloutOf),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    right: _semaforoOpen ? 12 : null,
                    child: SemaforoPanel(
                      expanded: _semaforoOpen,
                      onToggle: () => _vm.setSemaforoOpen(!_semaforoOpen),
                    ),
                  ),
                  if (!_semaforoOpen)
                    Positioned(
                      right: 12,
                      top: 12,
                      child: ViewToggle(
                        routeView: _routeView,
                        onChanged: (v) {
                          // El mapa se reconstruye al volver; espera a onMapReady.
                          if (v) _ready = false;
                          _vm.setRouteView(v);
                        },
                      ),
                    ),
                  if (!_routeView && !_semaforoOpen)
                    Positioned(
                      right: 12,
                      top: 68,
                      child: Column(
                        children: [
                          MapControlButton(
                            icon: Icons.add_rounded,
                            label: 'Acercar',
                            onTap: () => _animateTo(
                              _map.camera.center,
                              math.min(_map.camera.zoom + 1, _maxZoom),
                            ),
                          ),
                          const SizedBox(height: 8),
                          MapControlButton(
                            icon: Icons.remove_rounded,
                            label: 'Alejar',
                            onTap: () => _animateTo(
                              _map.camera.center,
                              _map.camera.zoom - 1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          MapControlButton(
                            icon: Icons.my_location_rounded,
                            label: 'Mi ubicación',
                            busy: _locating,
                            onTap: _locate,
                          ),
                          const SizedBox(height: 8),
                          MapControlButton(
                            icon: Icons.zoom_out_map_rounded,
                            label: 'Ver todo el valle',
                            onTap: () =>
                                _fit(_visible.map((p) => p.position).toList()),
                          ),
                        ],
                      ),
                    ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: AnimatedSwitcher(
                      duration: AppMotion.of(context, AppMotion.medium),
                      switchInCurve: AppMotion.easeOut,
                      switchOutCurve: AppMotion.easeOut,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: selected == null
                          ? const SizedBox.shrink()
                          : PlaceCard(
                              key: ValueKey(selected.id),
                              place: selected,
                              state: stateOf(selected),
                              me: _me,
                              stop: content.stopNumber(selected),
                              reward: content.economy.visit,
                              onClose: _deselect,
                              onLearnMore: () =>
                                  context.go(Routes.place(selected.id)),
                              onRegister: () => context.push(
                                Routes.scan(placeId: selected.id),
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMap(
    PlaceState Function(Place) stateOf,
    RiverStatus? Function(Place) statusOf,
    String? Function(Place) calloutOf,
  ) {
    final size = _compact ? _compactNodeSize : _nodeSize;
    final nodeHeight = _compact ? size + 4 : PlaceNode.heightFor(size);
    // Ancla: el centro del círculo cae exactamente sobre la coordenada.
    final anchorY = 1 - 2 * ((size + 4) / 2) / nodeHeight;
    final dimMala = _river == River.zamora;
    final dimZam = _river == River.malacatos;

    Polyline river(List<LatLng> pts, Color color, bool dim) => Polyline(
      points: pts,
      color: color.withValues(alpha: dim ? 0.25 : 0.9),
      strokeWidth: 9,
      borderColor: Colors.white.withValues(alpha: dim ? 0.3 : 0.9),
      borderStrokeWidth: 3,
      strokeCap: StrokeCap.round,
      strokeJoin: StrokeJoin.round,
    );

    // Si el mapa cambia de tamaño antes de que el usuario lo toque (p. ej.
    // se cerró el teclado al venir de crear el perfil), se vuelve a encuadrar
    // la Zona Sur; si no, quedaría el encuadre calculado con el tamaño viejo.
    final map = FlutterMap(
      key: const ValueKey('map'),
      mapController: _map,
      options: MapOptions(
        // El recorrido empieza en la Zona Sur: se abre encuadrando sus paradas.
        initialCameraFit: _startFit,
        onPositionChanged: (camera, hasGesture) {
          if (hasGesture) _userMoved = true;
          final compact = camera.zoom < _labelZoom;
          if (compact != _compact) setState(() => _compact = compact);
        },
        minZoom: 11,
        maxZoom: _maxZoom,
        backgroundColor: AppColors.dark
            ? const Color(0xFF00081A)
            : const Color(0xFFEAF2FB),
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, _) => _deselect(),
        onMapReady: () {
          _ready = true;
          final focus = _selectedId;
          if (_centerOnMeWhenReady && _me != null) {
            _centerOnMeWhenReady = false;
            _animateTo(_me!, 16);
          } else if (focus != null) {
            final place = _content.placeById(focus);
            if (place != null) _focus(place);
          }
        },
      ),
      children: [
        TileLayer(
          // Teselas estándar de OpenStreetMap: sin API key. Su política de uso
          // pide identificar la app (userAgentPackageName) y mostrar atribución.
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.riova.riova',
          maxNativeZoom: 19,
          tileBuilder: (context, tile, _) => ColorFiltered(
            colorFilter: AppColors.dark ? _night : _tint,
            child: tile,
          ),
        ),
        PolylineLayer(
          polylines: [
            river(_content.riverMap.zamora, AppColors.zamora, dimZam),
            river(_content.riverMap.malacatos, AppColors.malacatos, dimMala),
            Polyline(
              points: _content.riverMap.zamora,
              color: Colors.white.withValues(alpha: dimZam ? 0.2 : 0.85),
              strokeWidth: 2,
              pattern: StrokePattern.dashed(segments: const [10, 12]),
            ),
            Polyline(
              points: _content.riverMap.malacatos,
              color: Colors.white.withValues(alpha: dimMala ? 0.2 : 0.85),
              strokeWidth: 2,
              pattern: StrokePattern.dashed(segments: const [10, 12]),
            ),
          ],
        ),
        MarkerLayer(
          markers: [
            for (final p in _visible)
              Marker(
                point: p.position,
                width: 132,
                height: nodeHeight,
                alignment: Alignment(0, anchorY),
                child: PlaceNode(
                  place: p,
                  size: size,
                  showLabel: !_compact,
                  state: stateOf(p),
                  status: statusOf(p),
                  callout: calloutOf(p),
                  selected: p.id == _selectedId,
                  onTap: () => _select(p),
                ),
              ),
            if (_me != null)
              Marker(point: _me!, width: 48, height: 48, child: const MeDot()),
          ],
        ),
        RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          showFlutterMapAttribution: false,
          attributions: [
            TextSourceAttribution('© OpenStreetMap contributors', onTap: () {}),
          ],
        ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        final size = c.biggest;
        if (_ready &&
            !_userMoved &&
            _selectedId == null &&
            _framedFor != size) {
          _framedFor = size;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_userMoved && _selectedId == null) {
              _map.fitCamera(_startFit);
            }
          });
        }
        _framedFor ??= size;
        return map;
      },
    );
  }

  /// Leve desaturación + tinte azul para que el mapa combine con la app.
  /// Modo oscuro: invierte el brillo y gira el tono 180° (el agua sigue
  /// azul y los parques verdes) con un fondo azul noche.
  static const _night = ColorFilter.matrix(<double>[
    0.488, -1.216, -0.122, 0, 217, //
    -0.362, -0.366, -0.122, 0, 225, //
    -0.362, -1.216, 0.728, 0, 237, //
    0, 0, 0, 1, 0,
  ]);

  static const _tint = ColorFilter.matrix(<double>[
    0.86, 0.06, 0.04, 0, 6, //
    0.04, 0.88, 0.06, 0, 8, //
    0.04, 0.08, 0.92, 0, 16, //
    0, 0, 0, 1, 0,
  ]);
}

/// Interpolación lineal de coordenadas para animar la cámara.
class LatLngTween extends Tween<LatLng> {
  LatLngTween({required LatLng begin, required LatLng end})
    : super(begin: begin, end: end);

  @override
  LatLng lerp(double t) => LatLng(
    begin!.latitude + (end!.latitude - begin!.latitude) * t,
    begin!.longitude + (end!.longitude - begin!.longitude) * t,
  );
}
