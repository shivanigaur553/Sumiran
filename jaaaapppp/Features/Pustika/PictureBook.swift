//
//  PictureBook.swift
//  Sumiran
//  Owner: Drashya · Pustika
//
//  The picture book sheet for choosing a god.
//

import SwiftUI
import UIKit

// MARK: - The picture book: flip the pages, choose a picture to write

/// A sheet holding the picture book.
struct PictureBookSheet: View {
    var onChoose: (MantraArt) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                // the gods with a picture, in book order
                BookFrame {
                    PictureBook(arts: PustikaPicture.arts, onChoose: onChoose)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
            .background(JaapTheme.backdrop.ignoresSafeArea())
            .navigationTitle("Picture book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

/// The pages turn with the iPhone's page-curl, like a real book.
struct PictureBook: UIViewControllerRepresentable {
    let arts: [MantraArt]
    var onChoose: (MantraArt) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(arts: arts, onChoose: onChoose) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let book = UIPageViewController(transitionStyle: .pageCurl, navigationOrientation: .horizontal,
                                        options: [.spineLocation: NSNumber(value: UIPageViewController.SpineLocation.min.rawValue)])
        book.dataSource = context.coordinator
        book.isDoubleSided = false
        book.view.backgroundColor = .clear
        if let first = context.coordinator.pages.first {
            book.setViewControllers([first], direction: .forward, animated: false)
        }
        return book
    }

    func updateUIViewController(_ book: UIPageViewController, context: Context) {}

    final class Coordinator: NSObject, UIPageViewControllerDataSource {
        let pages: [UIViewController]

        init(arts: [MantraArt], onChoose: @escaping (MantraArt) -> Void) {
            pages = arts.enumerated().map { index, art in
                let host = UIHostingController(rootView: PictureBookPage(art: art, number: index + 1,
                                                                          total: arts.count, onChoose: onChoose))
                host.view.backgroundColor = UIColor(red: 0.973, green: 0.929, blue: 0.839, alpha: 1)   // parchment
                return host
            }
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerBefore viewController: UIViewController) -> UIViewController? {
            guard let index = pages.firstIndex(of: viewController), index > 0 else { return nil }
            return pages[index - 1]
        }

        func pageViewController(_ pageViewController: UIPageViewController,
                                viewControllerAfter viewController: UIViewController) -> UIViewController? {
            guard let index = pages.firstIndex(of: viewController), index < pages.count - 1 else { return nil }
            return pages[index + 1]
        }
    }
}

/// One page of the book: the finished picture, written with its mantra.
struct PictureBookPage: View {
    let art: MantraArt
    let number: Int
    let total: Int
    var onChoose: (MantraArt) -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Text(art.title)
                    .font(.gotu(24))
                    .foregroundStyle(Color(hex: 0x6B1F1F))
                Spacer()
                Text("\(number) / \(total)")
                    .font(.gotu(13))
                    .foregroundStyle(Color(hex: 0x8A6A50))
            }
            Text(art.pictureName)
                .font(.gotu(15))
                .foregroundStyle(Color(hex: 0xC0602A))
                .frame(maxWidth: .infinity, alignment: .leading)

            GeometryReader { geo in
                let layout: WritingLayout = WritingCache.goalLayout(for: art, mantras: 108)
                let side: CGFloat = min(geo.size.width, geo.size.height)
                WritingCanvas(layout: layout, progress: 1, time: 0, showPencil: false,
                              fontPoints: side * layout.fontUnit)
                    .frame(width: side, height: side)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            Text(art.words.joined(separator: " "))
                .font(.gotu(20))
                .foregroundStyle(Color(hex: 0x3A2A24))

            Button {
                onChoose(art)
            } label: {
                Text("Write this page")
                    .font(.gotu(16))
                    .foregroundStyle(JaapTheme.onAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(JaapTheme.gold, in: Capsule())
            }
        }
        .padding(20)
        .background(
            // the spine shadow at the left edge of the page
            LinearGradient(colors: [Color.black.opacity(0.10), Color.clear], startPoint: .leading, endPoint: .init(x: 0.06, y: 0.5))
        )
    }
}
