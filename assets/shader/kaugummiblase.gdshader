shader_type spatial;
// Riesenblase, Rueckwand (wird zuerst gemalt, kommt mit der Vorderwand als naechstem Durchgang). duenn 0..1: undurchsichtig rosa bis fast klar mit Schlieren
render_mode blend_mix, cull_front, depth_draw_never, ambient_light_disabled, shadows_disabled;
#define SEITE .7
#include "kaugummiblase.gdshaderinc"
