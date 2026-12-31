shader_type spatial;
render_mode unshaded;

uniform bool ViewSpace = true; // normals relative to the camera, as 2D normal maps need (side view and top-down)
uniform bool WorldSpace = true; // when ViewSpace is off: toggle between world and local space
uniform bool RemapRange = false; // remap from -1..1 to 0..1

// The viewport converts its output to sRGB, so undo that here to keep the exported values exact
// (a surface facing the camera must export as 128, 128, 255)
vec3 srgb_to_linear( vec3 c )
{
    return mix( pow( ( c + 0.055 ) / 1.055, vec3( 2.4 ) ), c / 12.92, lessThan( c, vec3( 0.04045 ) ) );
}

void fragment()
{
    vec3 n = normalize( NORMAL ); // View space normal
    if ( ViewSpace == false )
    {
        // World space normal
        vec4 Wn = INV_VIEW_MATRIX * vec4( NORMAL, 0.0 );
        if ( WorldSpace == false ) // Local space normal
        {
            Wn = inverse( MODEL_MATRIX ) * Wn;
        }
        n = Wn.rgb;
    }
    if ( RemapRange == true )
    {
        ALBEDO = srgb_to_linear( ( n + 1.0 ) / 2.0 );
    }
    else
    {
        ALBEDO = n;
    }
}
