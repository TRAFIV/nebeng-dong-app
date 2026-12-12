/*
 * Peta di form Rute (Leaflet + OpenStreetMap, pencarian Photon seperti aplikasi).
 * Nilai form disambungkan lewat $wire.$entangle sehingga tetap tersimpan oleh Filament.
 */
(() => {
  const PADANG = [-0.9300, 100.4000];
  const PHOTON = 'https://photon.komoot.io';
  const TILE = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  const ATTRIBUTION = '&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>';

  const pin = (color) => L.divIcon({
    className: 'nd-marker',
    html: `<span style="--nd-pin:${color}"></span>`,
    iconSize: [28, 36],
    iconAnchor: [14, 34],
  });

  const baseMap = (el, center, zoom) => {
    const map = L.map(el, { scrollWheelZoom: false }).setView(center, zoom);
    L.tileLayer(TILE, { maxZoom: 19, attribution: ATTRIBUTION }).addTo(map);
    // Peta di langkah wizard/tab yang tersembunyi perlu diukur ulang saat tampil.
    new ResizeObserver(() => map.invalidateSize()).observe(el);
    return map;
  };

  const num = (value) => {
    const n = parseFloat(String(value ?? '').replace(',', '.'));
    return Number.isFinite(n) ? n : null;
  };

  const describe = (p) => {
    const street = [p.street, p.housenumber].filter(Boolean).join(' ');
    const label = p.name || street || p.district || p.city || 'Titik di peta';
    const address = [street, p.district || p.locality, p.city || p.county, p.state]
      .filter((part, i, all) => part && part !== label && all.indexOf(part) === i)
      .join(', ');
    return { label, address };
  };

  window.ndLocationPicker = (cfg) => ({
    lat: cfg.lat,
    lng: cfg.lng,
    label: cfg.label,
    address: cfg.address,
    query: '',
    results: [],
    searching: false,
    error: '',
    map: null,
    marker: null,
    timer: null,

    init() {
      const lat = num(this.lat);
      const lng = num(this.lng);
      const has = lat !== null && lng !== null;
      this.map = baseMap(this.$refs.map, has ? [lat, lng] : PADANG, has ? 16 : 12);
      if (has) this.placeMarker([lat, lng]);
      this.map.on('click', (e) => this.pick(e.latlng.lat, e.latlng.lng, true));
      this.$watch('lat', () => this.syncFromFields());
      this.$watch('lng', () => this.syncFromFields());
    },

    placeMarker(latlng) {
      if (this.marker) {
        this.marker.setLatLng(latlng);
        return;
      }
      this.marker = L.marker(latlng, { icon: pin(cfg.color), draggable: true, keyboard: true })
        .addTo(this.map);
      this.marker.on('dragend', () => {
        const p = this.marker.getLatLng();
        this.pick(p.lat, p.lng, true);
      });
    },

    syncFromFields() {
      const lat = num(this.lat);
      const lng = num(this.lng);
      if (lat === null || lng === null) return;
      this.placeMarker([lat, lng]);
    },

    async pick(lat, lng, lookUp) {
      this.lat = Number(lat.toFixed(7));
      this.lng = Number(lng.toFixed(7));
      this.placeMarker([this.lat, this.lng]);
      if (!lookUp) return;
      try {
        const res = await fetch(`${PHOTON}/reverse?lat=${this.lat}&lon=${this.lng}&limit=1`);
        const feature = (await res.json()).features?.[0];
        if (feature) {
          const place = describe(feature.properties);
          this.label = place.label;
          this.address = place.address;
        }
      } catch (e) {
        this.error = 'Nama tempat tidak ditemukan. Isi nama tempat sendiri, ya.';
      }
    },

    search() {
      clearTimeout(this.timer);
      this.error = '';
      const q = this.query.trim();
      if (q.length < 3) {
        this.results = [];
        return;
      }
      this.timer = setTimeout(async () => {
        this.searching = true;
        try {
          const center = this.map.getCenter();
          const url = `${PHOTON}/api/?q=${encodeURIComponent(q)}&lat=${center.lat}&lon=${center.lng}&limit=5`;
          const data = await (await fetch(url)).json();
          this.results = (data.features ?? []).map((f) => ({
            ...describe(f.properties),
            lat: f.geometry.coordinates[1],
            lng: f.geometry.coordinates[0],
          }));
          if (this.results.length === 0) this.error = 'Tempat tidak ditemukan. Coba kata lain atau klik langsung di peta.';
        } catch (e) {
          this.error = 'Pencarian gagal. Periksa koneksi, atau klik langsung di peta.';
        } finally {
          this.searching = false;
        }
      }, 400);
    },

    choose(place) {
      this.label = place.label;
      this.address = place.address;
      this.results = [];
      this.query = '';
      this.pick(place.lat, place.lng, false);
      this.map.flyTo([place.lat, place.lng], 16, { duration: 0.6 });
    },
  });

  window.ndRoutePreview = (cfg) => ({
    coords: cfg.coords,
    distance: cfg.distance,
    duration: cfg.duration,
    oLat: cfg.oLat, oLng: cfg.oLng, dLat: cfg.dLat, dLng: cfg.dLng,
    map: null,
    layer: null,

    init() {
      this.map = baseMap(this.$refs.map, PADANG, 12);
      this.layer = L.layerGroup().addTo(this.map);
      ['coords', 'oLat', 'oLng', 'dLat', 'dLng'].forEach((key) => this.$watch(key, () => this.draw()));
      this.draw();
    },

    get km() {
      const m = num(this.distance);
      return m ? `${(m / 1000).toLocaleString('id-ID', { maximumFractionDigits: 1 })} km` : null;
    },

    get minutes() {
      const s = num(this.duration);
      return s ? `±${Math.max(1, Math.round(s / 60))} menit` : null;
    },

    draw() {
      this.layer.clearLayers();
      const bounds = [];
      const from = [num(this.oLat), num(this.oLng)];
      const to = [num(this.dLat), num(this.dLng)];
      let line = [];
      try {
        const raw = typeof this.coords === 'string' ? JSON.parse(this.coords || '[]') : (this.coords ?? []);
        line = raw.map(([lng, lat]) => [lat, lng]);
      } catch (e) {
        line = [];
      }
      if (line.length > 1) {
        L.polyline(line, { color: '#E9461D', weight: 5, opacity: 0.85 }).addTo(this.layer);
        bounds.push(...line);
      }
      if (from.every((v) => v !== null)) {
        L.marker(from, { icon: pin('#E9461D') }).addTo(this.layer);
        bounds.push(from);
      }
      if (to.every((v) => v !== null)) {
        L.marker(to, { icon: pin('#1E8A5A') }).addTo(this.layer);
        bounds.push(to);
      }
      if (bounds.length > 1) this.map.fitBounds(bounds, { padding: [24, 24] });
      else if (bounds.length === 1) this.map.setView(bounds[0], 15);
    },
  });
})();
