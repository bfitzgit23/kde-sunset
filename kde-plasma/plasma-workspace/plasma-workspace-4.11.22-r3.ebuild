# Copyright 1999-2017 Gentoo Foundation
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DECLARATIVE_REQUIRED="optional"
KMNAME="kde-workspace"
KMMODULE="plasma"
OPENGL_REQUIRED="always"
WEBKIT_REQUIRED="optional"
inherit kde4-meta

DESCRIPTION="Plasma: KDE desktop framework"
KEYWORDS="~amd64 ~arm ~x86 ~amd64-linux ~x86-linux"
IUSE="debug gps json +pim qalculate +declarative webkit +dbusmenu"

COMMONDEPEND="
	dbusmenu? ( dev-libs/libdbusmenu-qt[qt4(-)] )
	>=dev-qt/qtcore-4.8.4-r3:4
	kde-frameworks/kactivities:4
	kde-plasma/kephal:4
	kde-plasma/ksysguard:4
	kde-plasma/libkworkspace:4
	kde-plasma/libplasmaclock:4[pim?]
	kde-plasma/libplasmagenericshell:4
	kde-plasma/libtaskmanager:4
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXi
	x11-libs/libXrender
	gps? ( >=sci-geosciences/gpsd-2.37 )
	json? ( dev-libs/qjson )
	pim? ( $(add_kdeapps_dep kdepimlibs) )
	qalculate? ( sci-libs/libqalculate )
"
DEPEND="${COMMONDEPEND}
	dev-libs/boost
	x11-base/xorg-proto
"
RDEPEND="${COMMONDEPEND}
	$(add_kdeapps_dep plasma-runtime)
"

PATCHES=(
	"${FILESDIR}/${P}-webkit.patch"
	"${FILESDIR}/${P}-optional-qtdeclarative.patch"
	"${FILESDIR}/${P}-optional-qml-sweep.patch"
	"${FILESDIR}/${P}-optional-qml-shell.patch"
	"${FILESDIR}/${P}-bbcukmet-contains.patch"
	"${FILESDIR}/${P}-plasma-akonadi-cxx11.patch"
	"${FILESDIR}/${P}-rss-cxx11.patch"
)


KMEXTRA="
	appmenu/
	ktouchpadenabler/
	statusnotifierwatcher/
"
KMEXTRACTONLY="
	kcheckpass/
	krunner/dbus/org.freedesktop.ScreenSaver.xml
	krunner/dbus/org.kde.krunner.App.xml
	ksmserver/org.kde.KSMServerInterface.xml
	ksmserver/screenlocker/
	libs/kephal/
	libs/kworkspace/
	libs/taskmanager/
	libs/plasmagenericshell/
	libs/ksysguard/
	libs/kdm/kgreeterplugin.h
	ksysguard/
"

src_unpack() {
	if kde4_use_handbook ; then
		KMEXTRA+=" doc/plasma-desktop"
	fi

	kde4-meta_src_unpack
}

src_prepare() {
	kde4-meta_src_prepare

	# KDeclarative and friends are soft dependencies; this downgrades the
	# find_package() blocks and defines HAVE_QTDECLARATIVE for the sources
	# guarded by it.  Done here instead of by a patch: the block sits at a
	# different offset in different 4.11.22 snapshots and the hunk was
	# rejected there.
	kde4_make_qml_optional DBusMenuQt QImageBlitz

	# appmenu and the status notifier data engine draw their menus with
	# DBusMenuQt, and both must be skipped when the library is not there.  The
	# blitz patch that did this is rejected by patch(1) on this snapshot: its
	# first hunk does not match, and its second hunk names
	# plasma/generic/dataengines/CMakeLists.txt, which is not in every extracted
	# tree.  The same edit is done here, where an offset cannot hurt.
	_guard_on_dbusmenu() {
		local file=$1 want=$2 ln
		[[ -f ${file} ]] || return 0
		# Compare the trimmed line, not a regex: the parentheses in these
		# CMake calls are only text, and grep -E would read them as a group.
		ln=$(awk -v want="${want}" '
			{ t = $0; sub(/^[ \t]+/, "", t); sub(/[ \t]+$/, "", t);
			  if (t == want) { print NR; exit } }' "${file}")
		[[ -n ${ln} ]] || return 0
		{
			head -n $((ln - 1)) "${file}" || exit 1
			printf '%s\n' "if(DBUSMENUQT_FOUND)"
			sed -n "${ln}p" "${file}" || exit 1
			printf '%s\n' "endif(DBUSMENUQT_FOUND)"
			tail -n +$((ln + 1)) "${file}" || exit 1
		} > "${file}.guard" || return 1
		mv "${file}.guard" "${file}" || return 1
		awk '!/^[ \t]*endif\(DBUSMENUQT_FOUND\)[ \t]*$/ { next }
		     { found = 1 } END { exit(found ? 0 : 1) }' "${file}" || return 1
		return 0
	}
	_guard_on_dbusmenu "${S}/CMakeLists.txt" \
		'macro_optional_add_subdirectory(appmenu)' ||
		die "failed to guard appmenu in ${S}/CMakeLists.txt"
	_guard_on_dbusmenu "${S}/plasma/generic/dataengines/CMakeLists.txt" \
		'add_subdirectory(statusnotifieritem)' ||
		die "failed to guard the status notifier engine"

	# FindQalculate.cmake asks pkg-config for "cln --libs" with exec_program(),
	# which captures stderr as well: when cln.pc is missing, the error text lands
	# in CLN_LIBRARIES and the newline it carries corrupts build.ninja
	# ("build.ninja: expected '=', got identifier").  qalculate_engine.cpp only
	# uses the libqalculate API and libqalculate links libcln itself, so the
	# runner does not need that flag.
	local calculator="${S}/plasma/generic/runners/calculator/CMakeLists.txt"
	if grep -q '${CLN_LIBRARIES}' "${calculator}" ; then
		sed -i 's/ ${CLN_LIBRARIES}//' "${calculator}" ||
			die "failed to drop CLN_LIBRARIES from ${calculator}"
	fi
	if grep -q '${CLN_LIBRARIES}' "${calculator}" ; then
		die "CLN_LIBRARIES is still referenced in ${calculator}"
	fi
	# KDE4's kmenuedit and systemsettings are installed as kmenuedit4 and
	# systemsettings4 so they stop colliding with Plasma 6, so the launchers here
	# have to ask for the suffixed names: kickoff's "Edit Applications" action and
	# the favourites/models entries that reference the settings service.
	local ref
	for ref in plasma/desktop/applets/kickoff/applet/applet.cpp plasma/desktop/applets/kickoff/simpleapplet/simpleapplet.cpp; do
		[[ -f ${S}/${ref} ]] || continue
		sed -i -e 's/KProcess::execute("kmenuedit")/KProcess::execute("kmenuedit4")/' "${S}/${ref}" || die "failed to redirect kmenuedit launch in ${ref}"
	done
	for ref in plasma/desktop/applets/kickoff/core/favoritesmodel.cpp plasma/desktop/applets/kickoff/core/models.cpp plasma/netbook/containments/sal/models/favouritesmodel.cpp; do
		[[ -f ${S}/${ref} ]] || continue
		sed -i -e 's/"systemsettings"/"systemsettings4"/' "${S}/${ref}" || die "failed to redirect the systemsettings service in ${ref}"
	done
}


src_configure() {
	local mycmakeargs=(
		-DWITH_NepomukCore=OFF
		-DWITH_Soprano=OFF
		-DWITH_Xmms=OFF
		-DWITH_KDEWEBKIT="$(usex webkit)"
		-DCMAKE_DISABLE_FIND_PACKAGE_KDeclarative="$(usex !declarative)"
		-DCMAKE_DISABLE_FIND_PACKAGE_QtDeclarative="$(usex !declarative)"
		-DCMAKE_DISABLE_FIND_PACKAGE_QtWebKit="$(usex !webkit)"
		-DCMAKE_DISABLE_FIND_PACKAGE_KDEWebKit="$(usex !webkit)"
		-DCMAKE_DISABLE_FIND_PACKAGE_DBusMenuQt="$(usex !dbusmenu)"
		-DWITH_libgps="$(usex gps)"
		-DWITH_QJSON="$(usex json)"
		-DWITH_Akonadi="$(usex pim)"
		-DWITH_KdepimLibs="$(usex pim)"
		-DWITH_PythonLibs=OFF
		-DWITH_qalculate="$(usex qalculate)"
	)

	kde4-meta_src_configure
}

src_install() {
	kde4-meta_src_install
}
