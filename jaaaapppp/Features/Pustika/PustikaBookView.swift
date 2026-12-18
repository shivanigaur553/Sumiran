//
//  PustikaBookView.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The Pustika tab: your book of finished pages.
//

import SwiftUI
import UIKit

// MARK: - Mantra Pustika

struct PustikaView: View {
    @ObservedObject var store: JaapStore
    @AppStorage("userName") private var userName = ""
    @State private var writing: MantraArt?

    private var arts: [MantraArt] { PustikaPicture.arts }

    /// The latest finished page for each god.
    private func finished(_ art: MantraArt) -> PustikaPage? {
        store.pages.last(where: { $0.deity == art.deity })
    }

    private var doneCount: Int { arts.filter { finished($0) != nil }.count }

    var body: some View {
        NavigationStack {
            ZStack {
                PothiCloth()

                VStack(spacing: 0) {
                    VStack(spacing: 4) {
                        Text(userName.isEmpty ? "Mantra Pustika" : "\(userName)'s Pustika")
                            .font(.gotu(30))
                            .foregroundStyle(JaapTheme.onAccent)          // cream on the red cloth
                        if doneCount > 0 {
                            Text("\(doneCount) of \(arts.count) pictures written")
                                .font(.gotu(14))
                                .foregroundStyle(JaapTheme.onAccent.opacity(0.75))
                        }
                    }
                    .padding(.top, 18)
                    .padding(.horizontal, 60)       // clear of the close button

                    BookFrame {
                        PustikaBookPager(pages: bookPages)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, 18)
                    .frame(maxHeight: 560)


                    if !store.pages.isEmpty {
                        writtenShelf
                            .padding(.top, 14)
                    }
                    Spacer(minLength: 8)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $writing) { art in
                WritePustikaView(initialArt: art, store: store)
            }
        }
    }

    private var bookPages: [AnyView] {
        var pages: [AnyView] = [AnyView(PustikaCoverPage(name: userName))]
        for (index, art) in arts.enumerated() {
            pages.append(AnyView(PustikaBookPageView(art: art, number: index + 1, finished: finished(art),
                                                     onWrite: { writing = art })))
        }
        return pages
    }

    /// The pages already written, small, on a shelf under the book.
    private var writtenShelf: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(store.pages.reversed()) { page in
                    NavigationLink {
                        PustikaDetailView(page: page)
                    } label: {
                        PustikaThumbnail(page: page)
                            .frame(width: 64, height: 64)
                            .background(Color(hex: 0xF8EDD6), in: RoundedRectangle(cornerRadius: 6))
                            .shadow(color: Color.black.opacity(0.18), radius: 3, x: 1, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 6)
        }
    }
}

/// The first page of the book.
struct PustikaCoverPage: View {
    let name: String

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x7A2E24), Color(hex: 0x5A1E18)], startPoint: .top, endPoint: .bottom)
            RoundedRectangle(cornerRadius: 6)
                .stroke(Color(hex: 0xD9A84E), lineWidth: 1.5)
                .padding(16)
            RoundedRectangle(cornerRadius: 4)
                .stroke(Color(hex: 0xD9A84E).opacity(0.5), lineWidth: 0.8)
                .padding(22)
            VStack(spacing: 14) {
                Text("॥ श्री ॥")
                    .font(.gotu(20))
                MiniLotus(size: 64, color: Color(hex: 0xE8B860))
                Text("Mantra")
                    .font(.gotu(34))
                Text("Pustika")
                    .font(.gotu(34))
                    .padding(.top, -14)
                if !name.isEmpty {
                    Text("of \(name)")
                        .font(.gotu(17))
                        .italic()
                        .padding(.top, 4)
                }
                HStack(spacing: 6) {
                    Text("Open the book")
                    Image(systemName: "arrow.right")
                }
                .font(.gotu(13))
                .opacity(0.8)
                .padding(.top, 18)
            }
            .foregroundStyle(Color(hex: 0xF3D9A0))
        }
    }
}

/// One page of the book: a god's picture, waiting to be written or already written.
struct PustikaBookPageView: View {
    let art: MantraArt
    let number: Int
    let finished: PustikaPage?
    var onWrite: () -> Void

    private var picture: PustikaPicture? { PustikaPicture.forArt(art.id) }

    /// A page without a picture: the name written line after line, faint until it has been written.
    private var namePage: some View {
        let name: String = art.words.joined(separator: " ")
        return VStack(spacing: 10) {
            ForEach(0..<9, id: \.self) { row in
                Text(Array(repeating: name, count: row % 2 == 0 ? 3 : 4).joined(separator: "  "))
                    .font(.gotu(row % 3 == 0 ? 22 : 18))
                    .foregroundStyle(Color(hex: row % 3 == 0 ? 0xC0602A : 0x6B1F1F).opacity(finished == nil ? 0.22 : 0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .padding(.horizontal, 22)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 2) {
                Text(picture?.title ?? art.title)
                    .font(.gotu(22))
                    .foregroundStyle(Color(hex: 0x4A1E1E))
                Text(art.words.joined(separator: " "))         // the name you chant for this picture
                    .font(.gotu(26))
                    .foregroundStyle(Color(hex: 0xC0602A))
            }
            .padding(.top, 18)

            if let asset = picture?.asset {
                CalligraphyPicture(asset: asset, name: art.words.joined(separator: " "), count: finished?.goal ?? 108,
                                   progress: finished == nil ? 0 : 1, tracing: 0.3)
                    .padding(.horizontal, 18)
            } else {
                namePage
            }

            Spacer(minLength: 0)

            if let finished {
                Text("Written on \(finished.date.formatted(date: .abbreviated, time: .omitted))")
                    .font(.gotu(13))
                    .italic()
                    .foregroundStyle(Color(hex: 0x7A5040))
                Button("Write it again", action: onWrite)
                    .font(.gotu(15))
                    .foregroundStyle(Color(hex: 0xC0602A))
            } else {
                Button(action: onWrite) {
                    HStack(spacing: 8) {
                        Image(systemName: "pencil.line")
                        Text("Write this page")
                    }
                    .font(.gotu(16))
                    .foregroundStyle(Color(hex: 0xFFF6E6))
                    .padding(.horizontal, 26)
                    .padding(.vertical, 12)
                    .background(Color(hex: 0x8A3A26), in: Capsule())
                }
                .buttonStyle(.plain)
            }

            Text("— \(number) —")
                .font(.gotu(12))
                .foregroundStyle(Color(hex: 0xA08060))
                .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            LinearGradient(colors: [Color(hex: 0xFFFBF1), Color(hex: 0xF8EEDC)], startPoint: .top, endPoint: .bottom)
        )
    }
}

/// The book's pages, turned with the iPhone's page-curl.
struct PustikaBookPager: UIViewControllerRepresentable {
    let pages: [AnyView]

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let book = UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal,
                                        options: [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.min.rawValue)])
        book.dataSource = context.coordinator
        book.isDoubleSided = false
        book.view.backgroundColor = .clear
        context.coordinator.update(pages)
        if let first = context.coordinator.hosts.first {
            book.setViewControllers([first], direction: .forward, animated: false)
        }
        return book
    }

    func updateUIViewController(_ book: UIPageViewController, context: Context) {
        context.coordinator.update(pages)       // a page just written shows in colour
    }

    final class Coordinator: NSObject, UIPageViewControllerDataSource {
        var hosts: [UIHostingController<AnyView>] = []

        func update(_ pages: [AnyView]) {
            if hosts.count == pages.count {
                for (host, page) in zip(hosts, pages) { host.rootView = page }
            } else {
                hosts = pages.map { page in
                    let host = UIHostingController(rootView: page)
                    host.view.backgroundColor = UIColor(red: 0.973, green: 0.929, blue: 0.839, alpha: 1)   // parchment
                    return host
                }
            }
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerBefore viewController: UIViewController) -> UIViewController? {
            guard let index = hosts.firstIndex(where: { $0 === viewController }), index > 0 else { return nil }
            return hosts[index - 1]
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerAfter viewController: UIViewController) -> UIViewController? {
            guard let index = hosts.firstIndex(where: { $0 === viewController }), index < hosts.count - 1 else { return nil }
            return hosts[index + 1]
        }
    }
}

struct PustikaDetailView: View {
    let page: PustikaPage
    @State private var replayStart: Date?

    var body: some View {
        let layout = WritingCache.layout(forPage: page)

        return ScrollView {
            VStack(spacing: 18) {
                Text(page.deity)
                    .font(.gotu(26))
                    .foregroundStyle(JaapTheme.brown)

                MantraWritingView(layout: layout, startDate: replayStart, onFinished: { replayStart = nil })
                    .aspectRatio(1, contentMode: .fit)
                    .paperStyle()

                Text(page.date.formatted(date: .long, time: .omitted))
                    .font(.gotu(12, relativeTo: .caption))
                    .foregroundStyle(JaapTheme.secondary)

                Button {
                    replayStart = Date()
                } label: {
                    Label("Watch it being written", systemImage: "pencil")
                        .font(.gotu(15))
                        .foregroundStyle(JaapTheme.brown)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(JaapTheme.card, in: Capsule())
                        .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
        .background(JaapTheme.backdrop.ignoresSafeArea())
        .navigationTitle("Pustika page")
        .navigationBarTitleDisplayMode(.inline)
    }
}
