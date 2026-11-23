# Maintainer: Hyprnux Team

# Built from an export of one commit (scripts/build-package.sh, or
# hyprnux-repo release), never in a git checkout: its working tree can hold
# uncommitted work that would ship in the package.
_d=${startdir:-}
while [[ -n $_d && $_d != / ]]; do
    if [[ -e $_d/.git ]]; then
        printf '==> ERROR: %s\n' "build from a commit: scripts/build-package.sh ${startdir##*/}" >&2
        exit 1
    fi
    _d=${_d%/*}
done
unset _d

# This folder's src/ holds the sources, and makepkg run here with the default
# BUILDDIR takes it as $srcdir: -f builds into it, -c and -C delete it.
if [[ -n ${startdir:-} && ${BUILDDIR:-} -ef $startdir ]]; then
    printf '==> ERROR: %s\n' "set BUILDDIR outside this folder (scripts/build-package.sh does)" >&2
    exit 1
fi

# The default wallpaper of the desktop, the lock screen and the login screen.
# collections/hyprnux/ holds the JPEG pictures and the index, which install
# with the five HEIF files as /usr/share/backgrounds/hyprnux/; another
# collection would go beside it as
# collections/hyprnux-<name>/. default.jpg is the dark picture, with its light
# twin and the HEIF file that holds both beside it. The previous set (dusk and
# sunrise) stays beside them under the hyprnux-dusk-sunrise names. Those
# pictures were generated with an AI image tool and chosen for Hyprnux.
# A dynamic wallpaper that follows the sun, hyprnux-globe, comes from the
# wallpapper project's examples, renamed; NOTICE says what is known of its
# terms. A dynamic wallpaper that follows the time of day, hyprnux-futur-town,
# with its thumbnail, was generated with Google's generative AI and chosen for
# Hyprnux. A calendar wallpaper that follows the season, the time of
# day and two holidays, hyprnux-temple-forest, with its thumbnail, was
# generated with Google's generative AI; hyprnux-wallpaper-pack made it from
# pictures kept outside this repository, whose sha256 are in
# sources/hyprnux-temple-forest/. The shell's wallpaper helper reads its
# schedule; outside the shell the temple stays on one picture. The shell
# depends on this package, never the other way: the pictures need nothing
# to install. docs/pictures.md lists the sha256 of every picture and says how
# to check them. collection.json, the folder's index for the
# shell and Settings, lists the five HEIF files as the wallpapers and hides
# the JPEGs. The five HEIF files are not in git: each is an asset of a
# release of the hyprnux-wallpapers repository on GitHub, sourced below with
# its sha256: these sums are the reference, the table of docs/pictures.md
# repeats them and the tests refuse a difference. docs/contributing.md says
# how a file gets there, and where a build finds it before the release exists
# (the mirror).

pkgname=hyprnux-wallpapers
pkgver=0.6.0
pkgrel=14
pkgdesc="Hyprnux default wallpapers"
arch=('any')
url="https://hyprnux.org"
# The pictures made for Hyprnux (the default set, dusk and sunrise, the town
# and the temple) are under CC BY 4.0, author Hyprnux, never MIT: MIT keeps no
# author. NOTICE gives each set its author and terms; MIT covers the tools
# and tests of this folder.
license=('CC-BY-4.0' 'MIT' 'LicenseRef-wallpapper-examples')
# This package was called hyprnux-backgrounds until build 12. An upgrade swaps
# one for the other (both install the same files), and a package that still
# depends on the old name is satisfied by this one. A shell before 0.1.0-14
# does not turn the calendar wallpaper: this package conflicts with it, so a
# partial upgrade cannot pair them, and still pulls no shell.
replaces=('hyprnux-backgrounds')
conflicts=('hyprnux-backgrounds' 'hyprnux-shell<0.1.0-14')
provides=("hyprnux-backgrounds=$pkgver")
options=('!debug')
source=('https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-default-wallpaper-1/hyprnux-default-wallpaper.heic'
        'https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-dusk-sunrise-1/hyprnux-dusk-sunrise.heic'
        'https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-globe-1/hyprnux-globe.heic'
        'https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-futur-town-1/hyprnux-futur-town.heic'
        'https://github.com/hyprnux/hyprnux-wallpapers/releases/download/hyprnux-temple-forest-1/hyprnux-temple-forest.heif')
sha256sums=('43120c2c348ef1a57aa2c843f61957aed0c3c4e6f05f69a24def3d01d046a3fd'
            '7360c037e873a6558db00cf639fa6adc192b537ec95ac78810df8d8943cbc410'
            'b561f6a49f942c57c27b2637a8e7da39310d38e639a18d2121abadd7e89b9130'
            '42047561b53097dfe14590ba74b5e11903e6b84458ea2080ef018508cf301571'
            'cc2fb38898183d22fa74fe0bdce855590b30f29af07a70f1c86a1c2ef5e1a7df')

package() {
    install -Dm644 "$startdir/LICENSE-MIT" "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
    install -m644 "$startdir/NOTICE" "$pkgdir/usr/share/licenses/$pkgname/NOTICE"
    install -dm755 "$pkgdir/usr/share/backgrounds/hyprnux"
    install -m644 "$startdir/collections/hyprnux/default.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/default.jpg"
    install -m644 "$startdir/collections/hyprnux/hyprnux-default-light.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-default-light.jpg"
    install -m644 "$srcdir/hyprnux-default-wallpaper.heic" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-default-wallpaper.heic"
    install -m644 "$startdir/collections/hyprnux/hyprnux-dusk-sunrise.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-dusk-sunrise.jpg"
    install -m644 "$startdir/collections/hyprnux/hyprnux-dusk-sunrise-light.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-dusk-sunrise-light.jpg"
    install -m644 "$srcdir/hyprnux-dusk-sunrise.heic" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-dusk-sunrise.heic"
    install -m644 "$startdir/collections/hyprnux/hyprnux-globe.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-globe.jpg"
    install -m644 "$srcdir/hyprnux-globe.heic" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-globe.heic"
    install -m644 "$startdir/collections/hyprnux/hyprnux-futur-town.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-futur-town.jpg"
    install -m644 "$srcdir/hyprnux-futur-town.heic" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-futur-town.heic"
    install -m644 "$startdir/collections/hyprnux/hyprnux-temple-forest.jpg" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-temple-forest.jpg"
    install -m644 "$srcdir/hyprnux-temple-forest.heif" "$pkgdir/usr/share/backgrounds/hyprnux/hyprnux-temple-forest.heif"
    install -m644 "$startdir/collections/hyprnux/collection.json" "$pkgdir/usr/share/backgrounds/hyprnux/collection.json"
}
