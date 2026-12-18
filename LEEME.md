# SwipeClean

App para iPhone al estilo SwipeWipe para limpiar tu galería:

- **Izquierda** → a la papelera (también con el botón ✕)
- **Derecha** → conservar (botón ♥)
- **↶** deshace el último gesto
- **🗑 (arriba a la derecha)** → revisa lo marcado, toca una foto para recuperarla y pulsa **Borrar**
- **Menú (arriba a la izquierda)** → solo fotos o solo vídeos, orden (recientes, antiguas o aleatorio) y estadísticas
- Los vídeos se reproducen en bucle, sin sonido salvo que toques el altavoz
- Recuerda lo que ya conservaste, así que puedes dejarlo y seguir otro día

Nada se borra hasta que confirmas en la papelera. Luego iOS pide su propia confirmación y los elementos van a **Fotos > Eliminado recientemente**, donde se quedan 30 días. Para liberar el espacio enseguida, vacía también esa carpeta.

## Cómo instalarla en tu iPhone

Necesitas un **Mac con Xcode 16 o posterior** (es gratis en la App Store) y un cable para el iPhone. Basta con un Apple ID normal: no hace falta pagar la cuenta de desarrollador.

1. Abre `SwipeClean.xcodeproj` con Xcode.
2. **Xcode > Settings > Accounts** → pulsa **+** y entra con tu Apple ID.
3. En el panel de la izquierda haz clic en el proyecto **SwipeClean**, ve a la pestaña **Signing & Capabilities** y en **Team** elige tu nombre (Personal Team).
   - Si da error con el *Bundle Identifier*, cámbialo por cualquier texto único, por ejemplo `com.tunombre.swipeclean`.
4. Conecta el iPhone por cable, desbloquéalo y pulsa **Confiar** si te lo pregunta.
5. En el iPhone activa **Ajustes > Privacidad y seguridad > Modo de desarrollador** (se reinicia).
6. En Xcode, arriba, elige tu iPhone como destino y pulsa **▶ (Run)**.
7. La primera vez el iPhone dirá que el desarrollador no es de confianza: ve a **Ajustes > General > VPN y gestión de dispositivos**, toca tu Apple ID y pulsa **Confiar**. Después abre la app.
8. Cuando la app lo pida, elige **Permitir acceso completo** a las fotos.

> Con un Apple ID gratuito la app deja de abrirse a los **7 días**. Para renovarla, conecta el iPhone y vuelve a pulsar ▶ en Xcode (no pierdes nada). Con la cuenta de pago de desarrollador (99 €/año) dura 1 año.

## Archivos

| Archivo | Qué hace |
|---|---|
| `PhotoLibrary.swift` | Permisos, cola de fotos, papelera, deshacer y borrado real |
| `SwipeCard.swift` | Tarjeta con gesto de deslizar, sellos BORRAR/MANTENER y vibración |
| `ContentView.swift` | Pantalla principal, botones, menú y pantallas de permisos |
| `ReviewView.swift` | Papelera: cuadrícula para recuperar o borrar |
| `MediaViews.swift` | Carga de imágenes y vídeos (también desde iCloud) |
