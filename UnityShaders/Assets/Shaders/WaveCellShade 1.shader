Shader "Custom/WaveCellShade1"
{
    Properties
    {
        // Cell shade
        _MainColor ("Color", Color) = (1,1,1,1)
        _LightStepFalloff ("Light Step Falloff", Range(0, 1)) = 0.1
        _AmbientLight ("Ambient Light", Color) = (0.0, 0.075, 0.15, 1)
        _Gloss ("Gloss", float) = 1
        _GlossStepFalloff ("Gloss Step Falloff", Range(0, 1)) = 0.1

        // Wave
        _Frequency ("Frequency", float) = 20
        _Speed ("Speed", float) = 0.5
        _Amplitude ("Amplitude", float) = 0.1
        _Axis ("Axis", Vector) = (0.1, 1, 0.1, 0)
    }

    SubShader
    {
        Tags { "RenderType"="Opaque" "RenderPipeline"="UniversalPipeline" }

        Pass
        {
            Name "ForwardLit"
            Tags { "LightMode"="UniversalForward" }

            HLSLPROGRAM
            #pragma vertex vert
            #pragma fragment frag

            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
            #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Lighting.hlsl"

            CBUFFER_START(UnityPerMaterial)
                float4 _MainColor;
                float4 _AmbientLight;
                float _Gloss;
                float _LightStepFalloff;
                float _GlossStepFalloff;
                float _Frequency;
                float _Speed;
                float _Amplitude;
                float4 _Axis;
            CBUFFER_END

            struct Attributes
            {
                float4 positionOS : POSITION;
                float3 normalOS   : NORMAL;
            };

            struct Varyings
            {
                float4 positionCS  : SV_POSITION;
                float3 normalWS    : TEXCOORD0;
                float3 positionWS  : TEXCOORD1;
            };

            Varyings vert(Attributes IN)
            {
                Varyings OUT;

                // Wave: move vertices up and down with a sine, per axis
                float4 time = _Speed * _Time * 200;
                float3 wave = sin(time.xyz + IN.positionOS.xyz * _Frequency) * _Amplitude;
                float3 displaced = IN.positionOS.xyz + wave * _Axis.xyz;

                VertexPositionInputs vp = GetVertexPositionInputs(displaced);
                VertexNormalInputs vn = GetVertexNormalInputs(IN.normalOS);

                OUT.positionCS = vp.positionCS;
                OUT.positionWS = vp.positionWS;
                OUT.normalWS = vn.normalWS;
                return OUT;
            }

            half4 frag(Varyings IN) : SV_Target
            {
                float3 normal = normalize(IN.normalWS);
                float3 viewDir = normalize(_WorldSpaceCameraPos - IN.positionWS);

                Light mainLight = GetMainLight();
                float3 lightDir = mainLight.direction;
                float3 lightColor = mainLight.color;

                // Direct light (cell banded)
                float diffuse = max(0, dot(lightDir, normal));
                diffuse = step(_LightStepFalloff, diffuse);
                float3 directDiffuse = lightColor * diffuse;

                // Specular (cell banded)
                float3 viewReflect = reflect(-viewDir, normal);
                float specular = max(0, dot(viewReflect, lightDir));
                specular = pow(specular, _Gloss);
                specular = step(_GlossStepFalloff, specular);
                float3 directSpecular = specular * lightColor;

                // Composite
                float3 diffuseLight = _AmbientLight.rgb + directDiffuse;
                float3 result = diffuseLight * _MainColor.rgb + directSpecular;

                return half4(result, 1);
            }
            ENDHLSL
        }
    }
}