import SwiftUI

struct WeFlixWordmarkView: View {
    var width: CGFloat = 150

    var body: some View {
        Image("WeFlixWordmark")
            .resizable()
            .scaledToFit()
            .frame(width: width)
            .accessibilityLabel("weflix") // i18n-ignore: brand name
    }
}
