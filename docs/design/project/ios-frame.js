// iOS device frame — plain JS (no JSX, no Babel). window.IOSDevice
// Same visual output as the previous ios-frame.jsx, trimmed to what the design uses:
// bezel + dynamic island + status bar + optional keyboard + home indicator.
(function () {
  var h = React.createElement;

  function svg(props, children) {
    return h('svg', props, children);
  }

  function StatusBar(p) {
    var c = p.dark ? '#fff' : '#000';
    return h('div', {
      style: {
        display: 'flex', gap: 154, alignItems: 'center', justifyContent: 'center',
        padding: '21px 24px 19px', boxSizing: 'border-box',
        position: 'relative', zIndex: 20, width: '100%'
      }
    }, [
      h('div', {
        key: 't',
        style: { flex: 1, height: 22, display: 'flex', alignItems: 'center', justifyContent: 'center', paddingTop: 1.5 }
      }, h('span', {
        style: { fontFamily: '-apple-system, "SF Pro", system-ui', fontWeight: 590, fontSize: 17, lineHeight: '22px', color: c }
      }, p.time || '9:41')),
      h('div', {
        key: 'g',
        style: { flex: 1, height: 22, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 7, paddingTop: 1, paddingRight: 1 }
      }, [
        svg({ key: 's', width: 19, height: 12, viewBox: '0 0 19 12' }, [
          h('rect', { key: 1, x: 0, y: 7.5, width: 3.2, height: 4.5, rx: 0.7, fill: c }),
          h('rect', { key: 2, x: 4.8, y: 5, width: 3.2, height: 7, rx: 0.7, fill: c }),
          h('rect', { key: 3, x: 9.6, y: 2.5, width: 3.2, height: 9.5, rx: 0.7, fill: c }),
          h('rect', { key: 4, x: 14.4, y: 0, width: 3.2, height: 12, rx: 0.7, fill: c })
        ]),
        svg({ key: 'w', width: 17, height: 12, viewBox: '0 0 17 12' }, [
          h('path', { key: 1, d: 'M8.5 3.2C10.8 3.2 12.9 4.1 14.4 5.6L15.5 4.5C13.7 2.7 11.2 1.5 8.5 1.5C5.8 1.5 3.3 2.7 1.5 4.5L2.6 5.6C4.1 4.1 6.2 3.2 8.5 3.2Z', fill: c }),
          h('path', { key: 2, d: 'M8.5 6.8C9.9 6.8 11.1 7.3 12 8.2L13.1 7.1C11.8 5.9 10.2 5.1 8.5 5.1C6.8 5.1 5.2 5.9 3.9 7.1L5 8.2C5.9 7.3 7.1 6.8 8.5 6.8Z', fill: c }),
          h('circle', { key: 3, cx: 8.5, cy: 10.5, r: 1.5, fill: c })
        ]),
        svg({ key: 'b', width: 27, height: 13, viewBox: '0 0 27 13' }, [
          h('rect', { key: 1, x: 0.5, y: 0.5, width: 23, height: 12, rx: 3.5, stroke: c, strokeOpacity: 0.35, fill: 'none' }),
          h('rect', { key: 2, x: 2, y: 2, width: 20, height: 9, rx: 2, fill: c }),
          h('path', { key: 3, d: 'M25 4.5V8.5C25.8 8.2 26.5 7.2 26.5 6.5C26.5 5.8 25.8 4.8 25 4.5Z', fill: c, fillOpacity: 0.4 })
        ])
      ])
    ]);
  }

  function Keyboard(p) {
    var dark = p.dark;
    var glyph = dark ? 'rgba(255,255,255,0.7)' : '#595959';
    var sugg = dark ? 'rgba(255,255,255,0.6)' : '#333';
    var keyBg = dark ? 'rgba(255,255,255,0.22)' : 'rgba(255,255,255,0.85)';

    var icons = {
      shift: svg({ width: 19, height: 17, viewBox: '0 0 19 17' }, h('path', { d: 'M9.5 1L1 9.5h4.5V16h8V9.5H18L9.5 1z', fill: glyph })),
      del: svg({ width: 23, height: 17, viewBox: '0 0 23 17' }, [
        h('path', { key: 1, d: 'M7 1h13a2 2 0 012 2v11a2 2 0 01-2 2H7l-6-7.5L7 1z', fill: 'none', stroke: glyph, strokeWidth: 1.6, strokeLinejoin: 'round' }),
        h('path', { key: 2, d: 'M10 5l7 7M17 5l-7 7', stroke: glyph, strokeWidth: 1.6, strokeLinecap: 'round' })
      ]),
      ret: svg({ width: 20, height: 14, viewBox: '0 0 20 14' }, h('path', { d: 'M18 1v6H4m0 0l4-4M4 7l4 4', fill: 'none', stroke: '#fff', strokeWidth: 1.8, strokeLinecap: 'round', strokeLinejoin: 'round' }))
    };

    function key(content, o) {
      o = o || {};
      return h('div', {
        key: o.k,
        style: {
          height: 42, borderRadius: 8.5,
          flex: o.flex ? 1 : undefined, width: o.w, minWidth: 0,
          background: o.ret ? '#08f' : keyBg,
          boxShadow: '0 1px 0 rgba(0,0,0,0.075)',
          display: 'flex', alignItems: 'center', justifyContent: 'center',
          fontFamily: '-apple-system, "SF Compact", system-ui',
          fontSize: o.fs || 25, fontWeight: 458, color: o.ret ? '#fff' : glyph
        }
      }, content);
    }

    function row(keys, pad) {
      return h('div', {
        style: { display: 'flex', gap: 6.5, justifyContent: 'center', padding: '0 ' + (pad || 0) + 'px' }
      }, keys.map(function (l) { return key(l, { flex: true, k: l }); }));
    }

    return h('div', {
      style: {
        position: 'relative', zIndex: 15, borderRadius: 27, overflow: 'hidden',
        padding: '11px 0 2px',
        display: 'flex', flexDirection: 'column', alignItems: 'center',
        boxShadow: dark ? '0 -2px 20px rgba(0,0,0,0.09)' : '0 -1px 6px rgba(0,0,0,0.018), 0 -3px 20px rgba(0,0,0,0.012)'
      }
    }, [
      h('div', {
        key: 'bg',
        style: {
          position: 'absolute', inset: 0, borderRadius: 27,
          backdropFilter: 'blur(12px) saturate(180%)',
          WebkitBackdropFilter: 'blur(12px) saturate(180%)',
          background: dark ? 'rgba(120,120,128,0.14)' : 'rgba(255,255,255,0.25)'
        }
      }),
      h('div', {
        key: 'rim',
        style: {
          position: 'absolute', inset: 0, borderRadius: 27,
          boxShadow: dark
            ? 'inset 0 0.5px 0 rgba(255,255,255,0.18), inset 0 -0.5px 0 rgba(255,255,255,0.08)'
            : 'inset 0 0.5px 0 rgba(255,255,255,0.9), inset 0 -0.5px 0 rgba(255,255,255,0.45)',
          pointerEvents: 'none'
        }
      }),
      h('div', {
        key: 'sug',
        style: {
          display: 'flex', gap: 20, alignItems: 'center',
          padding: '8px 22px 13px', width: '100%', boxSizing: 'border-box', position: 'relative'
        }
      }, ['"The"', 'the', 'to'].map(function (w, i) {
        return h(React.Fragment, { key: i }, [
          i > 0 ? h('div', { key: 'd', style: { width: 1, height: 25, background: '#ccc', opacity: 0.3 } }) : null,
          h('div', {
            key: 'w',
            style: {
              flex: 1, textAlign: 'center', fontFamily: '-apple-system, system-ui',
              fontSize: 17, color: sugg, letterSpacing: -0.43, lineHeight: '22px'
            }
          }, w)
        ]);
      })),
      h('div', {
        key: 'keys',
        style: {
          display: 'flex', flexDirection: 'column', gap: 13,
          padding: '0 6.5px', width: '100%', boxSizing: 'border-box', position: 'relative'
        }
      }, [
        h('div', { key: 'r1' }, row(['q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p'])),
        h('div', { key: 'r2' }, row(['a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l'], 20)),
        h('div', { key: 'r3', style: { display: 'flex', gap: 14.25, alignItems: 'center' } }, [
          key(icons.shift, { w: 45, k: 'shift' }),
          h('div', { key: 'mid', style: { display: 'flex', gap: 6.5, flex: 1 } },
            ['z', 'x', 'c', 'v', 'b', 'n', 'm'].map(function (l) { return key(l, { flex: true, k: l }); })),
          key(icons.del, { w: 45, k: 'del' })
        ]),
        h('div', { key: 'r4', style: { display: 'flex', gap: 6, alignItems: 'center' } }, [
          key('ABC', { w: 92.25, fs: 18, k: 'abc' }),
          key('', { flex: true, k: 'space' }),
          key(icons.ret, { w: 92.25, ret: true, k: 'ret' })
        ])
      ]),
      h('div', { key: 'sp', style: { height: 56, width: '100%', position: 'relative' } })
    ]);
  }

  function IOSDevice(p) {
    var dark = !!p.dark;
    return h('div', {
      'data-om-starter': 'ios-frame',
      style: {
        width: p.width || 402, height: p.height || 874, borderRadius: 48, overflow: 'hidden',
        position: 'relative', background: dark ? '#000' : '#F2F2F7',
        boxShadow: '0 40px 80px rgba(0,0,0,0.18), 0 0 0 1px rgba(0,0,0,0.12)',
        fontFamily: '-apple-system, system-ui, sans-serif',
        WebkitFontSmoothing: 'antialiased'
      }
    }, [
      h('div', {
        key: 'island',
        style: {
          position: 'absolute', top: 11, left: '50%', transform: 'translateX(-50%)',
          width: 126, height: 37, borderRadius: 24, background: '#000', zIndex: 50
        }
      }),
      h('div', { key: 'sb', style: { position: 'absolute', top: 0, left: 0, right: 0, zIndex: 10 } },
        h(StatusBar, { dark: dark })),
      h('div', { key: 'body', style: { height: '100%', display: 'flex', flexDirection: 'column' } }, [
        h('div', { key: 'content', style: { flex: 1, overflow: 'auto' } }, p.children),
        p.keyboard ? h(Keyboard, { key: 'kb', dark: dark }) : null
      ]),
      h('div', {
        key: 'home',
        style: {
          position: 'absolute', bottom: 0, left: 0, right: 0, zIndex: 60,
          height: 34, display: 'flex', justifyContent: 'center', alignItems: 'flex-end',
          paddingBottom: 8, pointerEvents: 'none'
        }
      }, h('div', {
        style: {
          width: 139, height: 5, borderRadius: 100,
          background: dark ? 'rgba(255,255,255,0.7)' : 'rgba(0,0,0,0.25)'
        }
      }))
    ]);
  }

  window.IOSDevice = IOSDevice;
  window.IOSStatusBar = StatusBar;
  window.IOSKeyboard = Keyboard;
})();
