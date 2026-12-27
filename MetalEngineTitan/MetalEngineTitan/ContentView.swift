import SwiftUI
import MetalKit

struct MetalView: NSViewRepresentable {
    func makeNSView(context: Context) -> MTKView {
        let mtkView = MTKView()
        
        // Creamos el renderer y lo guardamos en el coordinador para que no se destruya
        if let renderer = Renderer(metalView: mtkView) {
            context.coordinator.renderer = renderer
            mtkView.delegate = renderer
        }
        
        return mtkView
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        // Actualizaciones desde SwiftUI si fueran necesarias
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    class Coordinator {
        var renderer: Renderer?
    }
}

struct ContentView: View {
    var body: some View {
        MetalView()
            .frame(minWidth: 600, minHeight: 400)
            .ignoresSafeArea() // Opcional: extiende el renderizado hasta los bordes
    }
}
