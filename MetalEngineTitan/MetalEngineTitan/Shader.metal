//Importa la biblioteca estandar de Metal(vectores,matrices,funciones matematicas y calificadores de GPU)
#include <metal_stdlib>

//Evita escribir metal:: delante de cada tipo.
using namespace metal;


//Definimos las estructuras:
struct VertexOut { float4 position [[position]]; float4 color;};
struct VertexIn {float3 position; float4 color;};


struct Uniforms {
    float4x4 modelMatrix;
    float4x4 viewMatrix;
    float4x4 projectionMatrix;
};


//recibe la posicion y aplica las matrices de transformacion:
vertex  VertexOut vertexShader(const device VertexIn* vertices[[buffer(0)]],
                               constant Uniforms& uniforms [[buffer(1)]],
                               uint vertexID [[vertex_id]]){
    
    
    VertexOut out;
    float4 pos = float4(vertices[vertexID].position, 1.0);
    out.position = uniforms.projectionMatrix * uniforms.viewMatrix * uniforms.modelMatrix*pos;
    out.color = vertices[vertexID].color;
    return out;
    
    
}

//Pinta cada color:
fragment float4 fragmentShader(VertexOut in [[stage_in]]){
    
    
    return in.color;
}



