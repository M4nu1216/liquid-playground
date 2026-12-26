import SwiftUI
import PhotosUI

@main
struct LiquidPlaygroundApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

enum Forma: String, CaseIterable {
    case rettangolo = "Rettangolo"
    case cerchio = "Cerchio"
    case capsula = "Capsula"
    case ellisse = "Ellisse"
}

enum Sfondo: String, CaseIterable {
    case aurora = "Aurora"
    case tramonto = "Tramonto"
    case oceano = "Oceano"
    case bianco = "Bianco"

    var colori: [Color] {
        switch self {
        case .aurora: [.indigo, .teal, .mint]
        case .tramonto: [.purple, .pink, .orange]
        case .oceano: [.black, .blue, .cyan]
        case .bianco: [.white, .white]
        }
    }
}

struct ContentView: View {
    @State private var chiaro = false
    @State private var forma = Forma.rettangolo
    @State private var larghezza = 240.0
    @State private var altezzaForma = 200.0
    @State private var angoli = 48.0

    @State private var sfondo = Sfondo.aurora
    @State private var foto: UIImage?
    @State private var scelta: PhotosPickerItem?
    @State private var mostraFoto = false

    @State private var posizione = CGSize.zero
    @State private var partenza = CGSize.zero

    @State private var pannello = 320.0
    @State private var inizioPannello: Double?

    var sagoma: AnyShape {
        switch forma {
        case .rettangolo: AnyShape(RoundedRectangle(cornerRadius: angoli, style: .continuous))
        case .cerchio: AnyShape(Circle())
        case .capsula: AnyShape(Capsule())
        case .ellisse: AnyShape(Ellipse())
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                disegnoSfondo.ignoresSafeArea()

                Color.clear
                    .frame(width: larghezza, height: altezzaForma)
                    .contentShape(sagoma)
                    .glassEffect((chiaro ? Glass.clear : Glass.regular).interactive(), in: sagoma)
                    .offset(posizione)
                    .gesture(
                        DragGesture(coordinateSpace: .global)
                            .onChanged { v in
                                posizione = CGSize(width: partenza.width + v.translation.width,
                                                   height: partenza.height + v.translation.height)
                            }
                            .onEnded { _ in partenza = posizione }
                    )
                    .padding(.bottom, 120)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .overlay(alignment: .topTrailing) { menu.padding() }
            .overlay(alignment: .bottom) { controlli(massimo: geo.size.height - 20) }
        }
        .photosPicker(isPresented: $mostraFoto, selection: $scelta, matching: .images)
        .onChange(of: scelta) { _, nuova in
            Task {
                if let dati = try? await nuova?.loadTransferable(type: Data.self) {
                    foto = UIImage(data: dati)
                }
            }
        }
    }

    @ViewBuilder var disegnoSfondo: some View {
        if let foto {
            Color.clear
                .overlay { Image(uiImage: foto).resizable().scaledToFill() }
                .clipped()
        } else {
            ZStack {
                LinearGradient(colors: sfondo.colori, startPoint: .topLeading, endPoint: .bottomTrailing)
                if sfondo != .bianco {
                    // Figure colorate: fanno vedere la rifrazione del vetro
                    Circle().fill(.yellow).frame(width: 150).offset(x: -90, y: -180)
                    Circle().fill(.pink).frame(width: 220).offset(x: 110, y: 20)
                    Text("Liquid\nGlass")
                        .font(.system(size: 76, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .offset(y: -80)
                }
            }
        }
    }

    var menu: some View {
        Menu {
            Picker("Sfondo", selection: Binding(get: { sfondo }, set: { sfondo = $0; foto = nil })) {
                ForEach(Sfondo.allCases, id: \.self) { Text($0.rawValue) }
            }
            Button("Scegli una foto", systemImage: "photo") { mostraFoto = true }
            Button("Rimetti la forma al centro", systemImage: "scope") {
                posizione = .zero
                partenza = .zero
            }
        } label: {
            Image(systemName: "ellipsis").font(.title2).frame(width: 36, height: 36)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }

    func controlli(massimo: Double) -> some View {
        VStack(spacing: 0) {
            // Maniglia: trascina su o giù, oppure tocca
            Capsule()
                .fill(.secondary)
                .frame(width: 80, height: 6)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.spring) { pannello = pannello < 100 ? 320 : 44 }
                }
                .gesture(
                    DragGesture(coordinateSpace: .global)
                        .onChanged { v in
                            let inizio = inizioPannello ?? pannello
                            inizioPannello = inizio
                            pannello = min(max(inizio - v.translation.height, 44), massimo)
                        }
                        .onEnded { _ in
                            inizioPannello = nil
                            let tappe = [44, 320, massimo]
                            withAnimation(.spring) {
                                pannello = tappe.min { abs($0 - pannello) < abs($1 - pannello) }!
                            }
                        }
                )

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Vetro", selection: $chiaro) {
                        Text("Regular").tag(false)
                        Text("Clear").tag(true)
                    }
                    .pickerStyle(.segmented)

                    HStack {
                        Text("Forma").font(.title2.bold())
                        Spacer()
                        Picker("Forma", selection: $forma) {
                            ForEach(Forma.allCases, id: \.self) { Text($0.rawValue) }
                        }
                    }

                    Text("Dimensioni").font(.title2.bold())
                    cursore("Larghezza", $larghezza, 60...360)
                    cursore("Altezza", $altezzaForma, 60...500)
                    if forma == .rettangolo {
                        cursore("Angoli", $angoli, 0...120)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 24)
            }
            .opacity(pannello < 100 ? 0 : 1)
        }
        .frame(height: pannello)
        .clipped()
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: pannello < 100 ? 22 : 36, style: .continuous))
        .padding(.horizontal, 8)
    }

    func cursore(_ nome: String, _ valore: Binding<Double>, _ limiti: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            Text("\(nome): \(Int(valore.wrappedValue))")
            Slider(value: valore, in: limiti)
        }
    }
}
