import MetalKit

class Renderer: NSObject, MTKViewDelegate {
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    let pipelineState:MTLRenderPipelineState
    let vertexBuffer:MTLBuffer
    let indexBuffer: MTLBuffer
    let indexCount: Int
    var time:Float = 0;
    var viewMatrix = matrix_identity_float4x4
    var projectionMatrix = matrix_identity_float4x4
    
    
    init?(metalView: MTKView){
        //Obtener la GPU por defecto del sistema
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue() else{
            return nil
            
        }
        
        
        self.device = device
        self.commandQueue = commandQueue
        // Asignar la GPU a la vista de Metal
        metalView.device = device
        
        let library = device.makeDefaultLibrary()
        
        let vertexFunction = library?.makeFunction(name:"vertexShader")
        let fragmentFunction = library?.makeFunction(name: "fragmentShader")
        
        guard let vertexFunction = vertexFunction, let fragmentFunction = fragmentFunction else {
            
            return nil
        }
        
        let pipelineDescriptor = MTLRenderPipelineDescriptor()
        pipelineDescriptor.vertexFunction = vertexFunction
        pipelineDescriptor.fragmentFunction = fragmentFunction
        pipelineDescriptor.colorAttachments[0].pixelFormat = metalView.colorPixelFormat
        
        do {
            self.pipelineState = try device.makeRenderPipelineState(descriptor:pipelineDescriptor)
        }catch{
            
            print("Error to created of Pipeline  State: \(error)")
            return nil
        }
        
        
        //Este array define 4 vertices unicos de las esquinas de un cuadrado
        //dos triangulos pegados.
        
        //0 — arriba-izquierda: (-0.5, 0.5, 0.0) · rojo (1, 0, 0, 1)
        //1 — abajo-izquierda: (-0.5, -0.5, 0.0) · verde (0, 1, 0, 1)
        //2 - arriba-derecha : (0.5, 0.5, 0.0)   . azul  (0,0,1,1)
        //3 - abajo-derecha : (0.5, -0.5, 0.0)   . amarillo (1,1,0,1)
        
        
        let vertices: [Vertex] = [
            Vertex(position: SIMD3<Float>(-0.5,  0.5, 0.0), color: SIMD4<Float>(1, 0, 0, 1)), // 0: arriba-izq
            Vertex(position: SIMD3<Float>(-0.5, -0.5, 0.0), color: SIMD4<Float>(0, 1, 0, 1)), // 1: abajo-izq
            Vertex(position: SIMD3<Float>( 0.5,  0.5, 0.0), color: SIMD4<Float>(0, 0, 1, 1)), // 2: arriba-der
            Vertex(position: SIMD3<Float>( 0.5, -0.5, 0.0), color: SIMD4<Float>(1, 1, 0, 1))  // 3: abajo-der
        ]
        
        //Array de UInt16 (6 elementos = 2 triangulos)
        let indices : [UInt16] = [
            
            
            0, 1, 2,//Primer triangulo
            2, 1, 3 //Segundo triangulo
        ]
        
        // Vertexlength undir indexLength calcula el size total de bytes  usando //.tride
        let vertexlength = MemoryLayout<Vertex>.stride * vertices.count
        guard let vBuffer = device.makeBuffer(bytes: vertices,length: vertexlength, options: .storageModeShared) else{
            return nil
            
        }
        
        let indexLength = MemoryLayout<UInt16>.stride * indices.count
        guard let iBuffer = device.makeBuffer(bytes: indices, length: indexLength, options: .storageModeShared) else{
            return nil
            
    }
        
        //Mantiene vivos los dos MTLBuffer en la instancia:self.vertexBuffer y self.indexBuffer
        
        self.vertexBuffer = vBuffer
        self.indexBuffer = iBuffer
        self.indexCount = indices.count
        
      
        
        
        
        
        super.init()
     
        metalView.clearColor = MTLClearColor(red: 0.0, green: 0.0, blue:0.0, alpha: 1.0)
        
        viewMatrix = lookAt(
            eye: SIMD3<Float>(0, 0, 2.5),
            target: SIMD3<Float>(0, 0, 0),
            up: SIMD3<Float>(0, 1, 0)
        )
        mtkView(metalView, drawableSizeWillChange: metalView.drawableSize)
    }
    
    // Se llama cuando cambia el tamaño de la ventana
    

    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        guard size.width > 0, size.height > 0 else { return }
        let aspectRatio = Float(size.width / size.height)
        let fovRadians = Float(60.0 * .pi / 180.0)
        projectionMatrix = perspective(
            fovYRadians: fovRadians,
            aspect: aspectRatio,
            near: 0.1,
            far: 100.0
        )
    }
        
        // Se llama en cada fotograma para dibujar
        func draw(in view: MTKView) {
            // 3. Obtener el descriptor del fotograma actual y la textura donde dibujar
            
            guard let renderPassDescriptor = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,                   let commandBuffer = commandQueue.makeCommandBuffer(),
                  let renderEncoder = commandBuffer.makeRenderCommandEncoder(descriptor: renderPassDescriptor)
                    else {
                return
            }
            
            // Aquí irían tus comandos de dibujo (triángulos, shaders, etc.)
            // Por ahora solo limpiamos la pantalla con el clearColor.
            
            
            renderEncoder.setRenderPipelineState(pipelineState)
            renderEncoder.setVertexBuffer(vertexBuffer, offset: 0, index: 0)
            
            
            time += 0.016
            var uniforms = Uniforms(
                modelMatrix: rotationZ(angle: time),
                viewMatrix: viewMatrix,
                projectionMatrix: projectionMatrix);           renderEncoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
            
            
            //le dice a la GPU type: .triangle interpreta los indices agrupados de 3 en 3
            
            // indexCount: indexCount lee 6 indices
            // indexType: .uint16 cada indice ocupa 2 bytes tiene que coincidir con UInt16

            //indexBuffer: indexBuffer: de donde sacar los indices
            // indexBufferOffset: 0 empieza desde el primer byte del indexBuffer
            
            
            renderEncoder.drawIndexedPrimitives(
                type: .triangle,
                indexCount: indexCount,
                indexType: .uint16,
                indexBuffer: indexBuffer,
                indexBufferOffset: 0
            )
            
            
            renderEncoder.endEncoding()
            
            // 4. Presentar el resultado en pantalla y enviar a la GPU
            commandBuffer.present(drawable)
            commandBuffer.commit()
            
           
        
        
        }
    }



struct Vertex{var position: SIMD3<Float>; var color:SIMD4<Float>}



private func rotationZ(angle: Float) -> simd_float4x4 {
    let c = cos(angle);
    let s = sin(angle);
    return  simd_float4x4(
        SIMD4<Float>(c, s, 0, 0),
        SIMD4<Float>(-s, c, 0, 0),
        SIMD4<Float>( 0, 0, 1, 0),
        SIMD4<Float>( 0, 0, 0, 1)
        
    )
}

struct Uniforms{
    
    var modelMatrix:simd_float4x4
    var viewMatrix: simd_float4x4
    var projectionMatrix: simd_float4x4
    
}


private func perspective(fovYRadians: Float, aspect: Float, near: Float, far: Float) -> simd_float4x4 {
    let y = 1.0 / tan(fovYRadians * 0.5)
    let x = y / aspect
    let z = far / (near - far)
    return simd_float4x4(
        SIMD4<Float>(x, 0, 0, 0),
        SIMD4<Float>(0, y, 0, 0),
        SIMD4<Float>(0, 0, z, -1),
        SIMD4<Float>(0, 0, z * near, 0)
    )
}

private func lookAt(eye: SIMD3<Float>, target: SIMD3<Float>, up:SIMD3<Float>) -> simd_float4x4{
    
    let z = simd_normalize(eye - target) // Hacia atras desde el objetivo
    let x = simd_normalize(simd_cross(up, z)) // Derecha
    let y = simd_cross(z, x)
    
    return simd_float4x4(
        
        SIMD4<Float>(x.x, y.x, z.x, 0),
        SIMD4<Float>(x.y, y.y, z.y, 0),
        SIMD4<Float>(x.z, y.z, z.z, 0),
        SIMD4<Float>(-simd_dot(x, eye), -simd_dot(y, eye), -simd_dot(z, eye), 1)
        
    )
    
}

