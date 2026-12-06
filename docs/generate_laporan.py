"""Membuat laporan Tugas 2 dalam format .docx.

Jalankan: python docs/generate_laporan.py
Hasil: docs/LAPORAN.docx
"""

from pathlib import Path

from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL, WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

FONT = "Times New Roman"
MONO = "Consolas"
OUT = Path(__file__).resolve().parent / "LAPORAN.docx"


# --------------------------------------------------------------------------
# Helper
# --------------------------------------------------------------------------


def set_style_font(style, size, bold=False, italic=False, color=None, name=FONT):
    style.font.name = name
    style.font.size = Pt(size)
    style.font.bold = bold
    style.font.italic = italic
    if color is not None:
        style.font.color.rgb = color
    rpr = style.element.get_or_add_rPr()
    rfonts = rpr.find(qn("w:rFonts"))
    if rfonts is None:
        rfonts = OxmlElement("w:rFonts")
        rpr.append(rfonts)
    for attr in ("w:ascii", "w:hAnsi", "w:eastAsia", "w:cs"):
        rfonts.set(qn(attr), name)


def setup_document(doc):
    section = doc.sections[0]
    section.page_width = Cm(21)
    section.page_height = Cm(29.7)
    section.top_margin = Cm(4)
    section.bottom_margin = Cm(3)
    section.left_margin = Cm(4)
    section.right_margin = Cm(3)

    normal = doc.styles["Normal"]
    set_style_font(normal, 12)
    normal.paragraph_format.line_spacing = 1.5
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY

    for name, size in (("Heading 1", 16), ("Heading 2", 14), ("Heading 3", 12)):
        style = doc.styles[name]
        set_style_font(style, size, bold=True, color=RGBColor(0, 0, 0))
        style.paragraph_format.space_before = Pt(18 if size > 12 else 12)
        style.paragraph_format.space_after = Pt(8)
        style.paragraph_format.line_spacing = 1.5
        style.paragraph_format.keep_with_next = True
        style.paragraph_format.alignment = WD_ALIGN_PARAGRAPH.LEFT

    for name in ("List Bullet", "List Number", "Caption"):
        style = doc.styles[name]
        set_style_font(style, 12)
        style.paragraph_format.line_spacing = 1.5
        style.paragraph_format.space_after = Pt(4)

    section.different_first_page_header_footer = True
    footer_p = section.footer.paragraphs[0]
    footer_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    _add_page_field(footer_p)


def _add_page_field(paragraph):
    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = "PAGE"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.append(begin)
    run._r.append(instr)
    run._r.append(end)
    run.font.name = FONT
    run.font.size = Pt(10)


def p(doc, text="", align=None, bold=False, italic=False, size=None,
      space_after=None, color=None):
    par = doc.add_paragraph()
    if align is not None:
        par.alignment = align
    if space_after is not None:
        par.paragraph_format.space_after = Pt(space_after)
    run = par.add_run(text)
    run.bold = bold
    run.italic = italic
    run.font.name = FONT
    if size is not None:
        run.font.size = Pt(size)
    if color is not None:
        run.font.color.rgb = color
    return par


def bullet(doc, text, level=0, numbered=False):
    style = "List Number" if numbered else "List Bullet"
    par = doc.add_paragraph(style=style)
    if level:
        par.paragraph_format.left_indent = Cm(0.75 * (level + 1))
    run = par.add_run(text)
    run.font.name = FONT
    return par


def caption(doc, text, before=Pt(2), after=Pt(12)):
    par = doc.add_paragraph()
    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    par.paragraph_format.space_before = before
    par.paragraph_format.space_after = after
    run = par.add_run(text)
    run.font.name = FONT
    run.font.size = Pt(11)
    return par


def shade(cell, color):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), color)
    tc_pr.append(shd)


def repeat_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    header = OxmlElement("w:tblHeader")
    header.set(qn("w:val"), "true")
    tr_pr.append(header)


def cell_text(cell, text, bold=False, size=10.5, align=None, color=None):
    cell.text = ""
    par = cell.paragraphs[0]
    if align is not None:
        par.alignment = align
    par.paragraph_format.space_after = Pt(0)
    par.paragraph_format.line_spacing = 1.15
    run = par.add_run(text)
    run.bold = bold
    run.font.name = FONT
    run.font.size = Pt(size)
    if color is not None:
        run.font.color.rgb = color
    cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER


def table(doc, caption_text, headers, rows, widths=None, size=10.5):
    caption(doc, caption_text, before=Pt(6), after=Pt(4))
    tbl = doc.add_table(rows=1, cols=len(headers))
    tbl.style = "Table Grid"
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = True

    header = tbl.rows[0]
    repeat_header(header)
    for i, text in enumerate(headers):
        cell_text(header.cells[i], text, bold=True, size=size,
                  align=WD_ALIGN_PARAGRAPH.CENTER)
        shade(header.cells[i], "D9E2F3")

    for row in rows:
        cells = tbl.add_row().cells
        for i, value in enumerate(row):
            align = WD_ALIGN_PARAGRAPH.CENTER if i == 0 else None
            cell_text(cells[i], str(value), size=size, align=align)

    if widths:
        for row in tbl.rows:
            for i, width in enumerate(widths):
                row.cells[i].width = Cm(width)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)
    return tbl


def code_block(doc, caption_text, lines):
    par = doc.add_paragraph()
    par.paragraph_format.space_after = Pt(4)
    run = par.add_run(caption_text)
    run.bold = True
    run.font.name = FONT
    run.font.size = Pt(10.5)

    tbl = doc.add_table(rows=1, cols=1)
    tbl.style = "Table Grid"
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    cell = tbl.cell(0, 0)
    shade(cell, "F2F2F2")
    cell.text = ""
    first = True
    for line in lines:
        if first:
            cp = cell.paragraphs[0]
            first = False
        else:
            cp = cell.add_paragraph()
        cp.paragraph_format.space_after = Pt(0)
        cp.paragraph_format.line_spacing = 1.0
        cr = cp.add_run(line if line else " ")
        cr.font.name = MONO
        cr.font.size = Pt(9)
    doc.add_paragraph().paragraph_format.space_after = Pt(2)


def figure(doc, label, title, instruction):
    tbl = doc.add_table(rows=1, cols=1)
    tbl.style = "Table Grid"
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    cell = tbl.cell(0, 0)
    shade(cell, "F7F7F7")
    cell.text = ""
    par = cell.paragraphs[0]
    par.alignment = WD_ALIGN_PARAGRAPH.CENTER
    par.paragraph_format.space_before = Pt(40)
    par.paragraph_format.space_after = Pt(40)
    run = par.add_run(f"[Sisipkan {label} di sini]\n{instruction}")
    run.italic = True
    run.font.name = FONT
    run.font.size = Pt(11)
    run.font.color.rgb = RGBColor(0x66, 0x66, 0x66)
    caption(doc, f"{label}  {title}", before=Pt(4), after=Pt(12))


def add_toc(doc):
    par = doc.add_paragraph()
    run = par.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = 'TOC \\o "1-3" \\h \\z \\u'
    sep = OxmlElement("w:fldChar")
    sep.set(qn("w:fldCharType"), "separate")
    text = OxmlElement("w:t")
    text.text = "Klik kanan di sini, lalu pilih Update Field untuk membuat daftar isi."
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.append(begin)
    run._r.append(instr)
    run._r.append(sep)
    run._r.append(text)
    run._r.append(end)


# --------------------------------------------------------------------------
# Isi dokumen
# --------------------------------------------------------------------------


def build():
    doc = Document()
    setup_document(doc)
    doc.core_properties.title = (
        "Implementasi Integrasi Fitur Perangkat Mobile dan Monetisasi "
        "pada Aplikasi Split The Bill"
    )
    doc.core_properties.subject = "Laporan Tugas 2"
    doc.core_properties.author = "Mahasiswa"

    # ---------------- Halaman judul ----------------
    p(doc, "", space_after=0)
    p(doc, "LAPORAN TUGAS 2", align=WD_ALIGN_PARAGRAPH.CENTER,
      bold=True, size=14, space_after=24)
    p(doc, "IMPLEMENTASI INTEGRASI FITUR PERANGKAT MOBILE DAN "
           "MONETISASI PADA APLIKASI SPLIT THE BILL",
      align=WD_ALIGN_PARAGRAPH.CENTER, bold=True, size=18, space_after=12)
    p(doc, "Studi Kasus: Aplikasi Patungan Tagihan Berbasis Flutter",
      align=WD_ALIGN_PARAGRAPH.CENTER, italic=True, size=12, space_after=36)
    p(doc, "[Logo Universitas]",
      align=WD_ALIGN_PARAGRAPH.CENTER, italic=True, size=12,
      color=RGBColor(0x88, 0x88, 0x88), space_after=36)

    identity = [
        ("Nama", "..................................................."),
        ("NIM", "..................................................."),
        ("Kelas", "..................................................."),
        ("Mata Kuliah", "..................................................."),
        ("Dosen Pengampu", "..................................................."),
        ("Program Studi", "..................................................."),
        ("Fakultas / Universitas", "..................................................."),
    ]
    for label, value in identity:
        par = doc.add_paragraph()
        par.alignment = WD_ALIGN_PARAGRAPH.CENTER
        par.paragraph_format.space_after = Pt(2)
        run = par.add_run(f"{label} : {value}")
        run.font.name = FONT
        run.font.size = Pt(12)

    p(doc, "", space_after=0)
    p(doc, "2026", align=WD_ALIGN_PARAGRAPH.CENTER, bold=True, size=14)
    doc.add_page_break()

    # ---------------- Daftar isi ----------------
    doc.add_heading("DAFTAR ISI", level=1)
    add_toc(doc)
    p(doc, "Catatan: setelah file dibuka di Microsoft Word, klik kanan pada "
           "daftar isi lalu pilih Update Field agar nomor halaman terisi "
           "otomatis.", italic=True, size=10)
    doc.add_page_break()

    # ---------------- BAB I ----------------
    doc.add_heading("BAB I PENDAHULUAN", level=1)

    doc.add_heading("1.1 Latar Belakang", level=2)
    p(doc, "Aplikasi Split The Bill merupakan aplikasi mobile berbasis Flutter "
           "yang membantu sekelompok orang menghitung pembagian tagihan secara "
           "adil. Satu orang bertindak sebagai penalang, sedangkan peserta lain "
           "cukup membayar sesuai pesanan masing-masing. Aplikasi mendukung "
           "input menu secara manual maupun melalui pemindaian struk belanja.")
    p(doc, "Tugas 2 meminta mahasiswa memilih dua dari tiga fitur lanjutan, "
           "yaitu Integrasi API Publik, Integrasi Fitur Perangkat Mobile, dan "
           "Monetisasi Aplikasi. Pada aplikasi ini dipilih dua fitur, yaitu "
           "Integrasi Fitur Perangkat Mobile berupa pemanfaatan kamera dan OCR "
           "untuk membaca struk, serta Monetisasi Aplikasi berupa iklan "
           "interstitial dan paywall dengan paket berbayar.")
    p(doc, "Kedua fitur tersebut saling melengkapi. Fitur kamera membuat proses "
           "input menjadi cepat, sedangkan monetisasi memberi model bisnis yang "
           "jelas tanpa menghilangkan fungsi inti aplikasi bagi pengguna gratis.")

    doc.add_heading("1.2 Rumusan Masalah", level=2)
    for text in [
        "Bagaimana mengintegrasikan kamera dan galeri perangkat untuk membaca "
        "struk belanja secara otomatis?",
        "Bagaimana merancang dan menerapkan monetisasi aplikasi dengan model "
        "freemium, iklan, dan paket berbayar?",
        "Bagaimana memastikan kedua fitur berjalan stabil dan dapat diuji pada "
        "perangkat Android?",
    ]:
        bullet(doc, text, numbered=True)

    doc.add_heading("1.3 Tujuan", level=2)
    for text in [
        "Mengimplementasikan fitur perangkat mobile berupa kamera dan OCR "
        "untuk memindai struk belanja.",
        "Mengimplementasikan monetisasi berupa iklan interstitial dan paywall "
        "tiga paket berbayar.",
        "Menguji kedua fitur sehingga dapat dibuktikan melalui pengujian "
        "otomatis dan pengujian pada perangkat.",
    ]:
        bullet(doc, text, numbered=True)

    doc.add_heading("1.4 Ruang Lingkup", level=2)
    for text in [
        "Aplikasi berjalan pada platform Android dengan minimum SDK 24.",
        "Pemindaian struk menggunakan kamera atau galeri dan diproses di "
        "perangkat menggunakan Google ML Kit.",
        "Monetisasi berupa iklan interstitial AdMob dan paywall tiga paket: "
        "bulanan, tahunan, dan lifetime.",
        "Iklan yang digunakan pada laporan ini adalah iklan uji resmi AdMob, "
        "sedangkan pembelian Premium masih disimulasikan secara lokal.",
    ]:
        bullet(doc, text)

    doc.add_heading("1.5 Manfaat", level=2)
    p(doc, "Secara praktis, aplikasi mempersingkat waktu input tagihan dan "
           "memberi model pendapatan yang dapat dikembangkan. Secara akademis, "
           "laporan ini menunjukkan penerapan integrasi perangkat mobile dan "
           "strategi monetisasi pada aplikasi nyata, termasuk batasan dan "
           "rencana pengembangannya.")

    # ---------------- BAB II ----------------
    doc.add_heading("BAB II LANDASAN TEORI", level=1)

    doc.add_heading("2.1 Flutter dan Aplikasi Mobile", level=2)
    p(doc, "Flutter adalah framework buatan Google untuk membangun aplikasi "
           "mobile dengan satu basis kode Dart. Flutter menyediakan widget "
           "antarmuka, akses ke plugin native, serta alat pengujian otomatis "
           "melalui flutter_test. Aplikasi ini menggunakan Flutter dengan "
           "target utama Android.")

    doc.add_heading("2.2 Integrasi Fitur Perangkat Mobile", level=2)
    doc.add_heading("2.2.1 Kamera dan Galeri", level=3)
    p(doc, "Plugin image_picker memungkinkan aplikasi membuka aplikasi kamera "
           "bawaan perangkat atau pemilih foto sistem. Pada Android modern, "
           "pemilih foto sistem tidak memerlukan izin penyimpanan tambahan, "
           "sehingga aplikasi hanya meminta akses kamera saat pengguna "
           "memilihnya. Gambar dapat dikompresi sebelum diproses untuk "
           "mengurangi waktu komputasi.")
    doc.add_heading("2.2.2 Optical Character Recognition (OCR)", level=3)
    p(doc, "Google ML Kit Text Recognition adalah pustaka OCR yang dapat "
           "membaca teks dari gambar. Pada aplikasi ini digunakan script Latin "
           "karena struk umumnya berisi huruf Latin dan angka. Proses OCR "
           "berjalan sepenuhnya di perangkat, sehingga foto struk tidak "
           "dikirim ke server dan fitur tetap dapat digunakan tanpa koneksi "
           "internet.")
    p(doc, "Hasil OCR berupa kumpulan baris teks dengan koordinat. Karena ML "
           "Kit sering memisahkan nama menu dan harga ke blok berbeda, baris "
           "disusun ulang berdasarkan posisi vertikal lalu horizontal sebelum "
           "diurai menjadi data menu.")

    doc.add_heading("2.3 Monetisasi Aplikasi", level=2)
    doc.add_heading("2.3.1 Model Freemium", level=3)
    p(doc, "Model freemium memberikan fitur inti secara gratis dan menawarkan "
           "fitur tambahan melalui pembayaran. Aplikasi ini membatasi jumlah "
           "menu pada paket Gratis, menampilkan iklan, dan mengunci fitur "
           "berbagi hasil. Paket Premium membuka seluruh batasan tersebut.")
    doc.add_heading("2.3.2 Iklan Interstitial", level=3)
    p(doc, "Iklan interstitial adalah iklan layar penuh yang muncul pada titik "
           "transisi alami, misalnya sebelum pengguna melihat hasil akhir. "
           "Google AdMob menyediakan format ini beserta unit iklan uji yang "
           "aman digunakan saat pengembangan.")
    doc.add_heading("2.3.3 Pembelian dalam Aplikasi", level=3)
    p(doc, "Pembelian dalam aplikasi (in-app purchase) di Google Play wajib "
           "menggunakan Google Play Billing. Pada tahap pengembangan, status "
           "Premium disimulasikan secara lokal agar seluruh pembatasan dapat "
           "diuji tanpa transaksi nyata. Untuk rilis produksi, pembelian dapat "
           "dihubungkan melalui RevenueCat sebagai lapisan entitlement.")

    doc.add_heading("2.4 Teknologi yang Digunakan", level=2)
    table(
        doc,
        "Tabel 2.1 Komponen dan teknologi yang digunakan",
        ["Kebutuhan", "Teknologi / Paket", "Versi"],
        [
            ["Framework aplikasi", "Flutter (Dart)", "3.x / 3.13"],
            ["Akses kamera dan galeri", "image_picker", "1.1.2"],
            ["Pembacaan teks struk", "google_mlkit_text_recognition", "0.13.1"],
            ["Iklan", "google_mobile_ads", "9.2.0"],
            ["Penyimpanan lokal", "shared_preferences", "2.5.6"],
            ["Login dan sinkronisasi", "Firebase Auth, Cloud Firestore", "5.1.0 / 7.1.0"],
            ["Berbagi hasil", "share_plus", "10.1.4"],
            ["Platform target", "Android (minSdk 24)", "-"],
        ],
        widths=[5.2, 6.2, 3.2],
    )

    # ---------------- BAB III ----------------
    doc.add_heading("BAB III PERANCANGAN", level=1)

    doc.add_heading("3.1 Gambaran Umum Aplikasi", level=2)
    p(doc, "Alur utama aplikasi adalah Beranda, Peserta, Pajak dan Biaya, Hasil, "
           "serta Riwayat. Pengguna menambahkan peserta, mengisi pesanan atau "
           "memindai struk, mengatur pajak, layanan, diskon, dan ongkir, lalu "
           "melihat rincian pembayaran tiap orang. Satu orang dipilih sebagai "
           "penalang yang menanggung sisa pembulatan.")

    doc.add_heading("3.2 Perancangan Fitur Scan Struk", level=2)
    p(doc, "Fitur scan struk dirancang dengan alur sebagai berikut:")
    for text in [
        "Pengguna menekan tombol Scan struk pada Beranda.",
        "Aplikasi menampilkan pilihan sumber gambar: kamera atau galeri.",
        "Gambar diambil melalui image_picker dengan kompresi otomatis.",
        "ML Kit membaca teks pada gambar di perangkat.",
        "Baris teks disusun berdasarkan posisi, lalu diurai oleh parser struk.",
        "Hasil parsing berupa daftar menu dimasukkan ke layar Peserta.",
        "Jika struk tidak terbaca, aplikasi menampilkan pesan dan tidak "
        "menghentikan alur.",
    ]:
        bullet(doc, text, numbered=True)

    doc.add_heading("3.3 Perancangan Monetisasi", level=2)
    p(doc, "Monetisasi menggunakan dua mekanisme: iklan untuk pengguna Gratis "
           "dan paywall untuk membuka Premium. Perbandingan hak akses disajikan "
           "pada Tabel 3.1.")
    table(
        doc,
        "Tabel 3.1 Perbandingan paket Gratis dan Premium",
        ["Aspek", "Gratis", "Premium"],
        [
            ["Jumlah menu per tagihan", "Maksimal 8 baris menu", "Tanpa batas"],
            ["Iklan interstitial", "1 kali per tagihan", "Tidak ada"],
            ["Bagikan ke WhatsApp", "Terkunci", "Aktif"],
            ["Salin ringkasan", "Terkunci", "Aktif"],
            ["Harga", "Rp0", "Rp5.000/bulan, Rp13.000/tahun, Rp18.000 sekali bayar"],
        ],
        widths=[4.4, 4.6, 5.6],
    )
    p(doc, "Batas 8 dihitung dari jumlah baris menu, bukan kuantitas. Satu baris "
           "dengan jumlah lima porsi tetap dihitung satu menu. Hal ini dibuat "
           "agar pembatasan terasa wajar dan tidak membingungkan pengguna.")

    p(doc, "Paywall dapat muncul dari beberapa titik konversi seperti pada "
           "Tabel 3.2.")
    table(
        doc,
        "Tabel 3.2 Titik konversi menuju paywall",
        ["No", "Pemicu", "Alasan yang ditampilkan"],
        [
            ["1", "Menambah menu ke-9", "Batas paket Gratis maksimal 8 menu"],
            ["2", "Menekan Bagikan Hasil", "Berbagi ke WhatsApp terkunci"],
            ["3", "Menekan Salin ringkasan", "Salin ringkasan terkunci"],
        ],
        widths=[1.4, 5.2, 8.0],
    )

    doc.add_heading("3.4 Struktur Data dan Berkas Utama", level=2)
    p(doc, "Data tagihan aktif disimpan di memori melalui BillController dan "
           "drafnya dipulihkan dari penyimpanan lokal. Riwayat disimpan di "
           "shared_preferences dan dicadangkan ke Cloud Firestore setelah "
           "pengguna login. Berkas utama untuk kedua fitur dijelaskan pada "
           "Tabel 3.3.")
    table(
        doc,
        "Tabel 3.3 Berkas utama implementasi",
        ["Berkas", "Peran"],
        [
            ["lib/scan_flow.dart", "Alur kamera/galeri dan pemanggilan OCR"],
            ["lib/ocr_service.dart", "Pembacaan teks dan pengurutan baris"],
            ["lib/receipt_rows.dart", "Parser struk menjadi daftar menu"],
            ["lib/ads.dart", "Inisialisasi AdMob dan pengaturan frekuensi iklan"],
            ["lib/tax.dart", "Menampilkan interstitial sebelum halaman Hasil"],
            ["lib/paywall.dart", "Tampilan tiga paket dan proses pembelian"],
            ["lib/premium.dart", "Status paket dan batas menu"],
            ["lib/result.dart", "Penguncian tombol bagikan dan salin"],
            ["lib/participants.dart", "Peringatan batas menu paket Gratis"],
        ],
        widths=[5.4, 8.6],
    )

    # ---------------- BAB IV ----------------
    doc.add_heading("BAB IV IMPLEMENTASI DAN PENGUJIAN", level=1)

    doc.add_heading("4.1 Integrasi Fitur Perangkat Mobile", level=2)
    doc.add_heading("4.1.1 Alur Implementasi", level=3)
    p(doc, "Tombol Scan struk memanggil fungsi scanReceipt pada berkas "
           "scan_flow.dart. Fungsi tersebut menampilkan bottom sheet sumber "
           "gambar, lalu memanggil ImagePicker. Potongan kode 4.1 menunjukkan "
           "proses pengambilan gambar.")
    code_block(doc, "Kode 4.1 Pengambilan gambar dari kamera atau galeri",
               [
                   "final source = await showSheet<ImageSource>(",
                   "  context, (ctx) => const _SourceSheet());",
                   "if (source == null) return null;",
                   "",
                   "final file = await ImagePicker().pickImage(",
                   "  source: source,",
                   "  imageQuality: 90,",
                   "  maxWidth: 2200,",
                   ");",
               ])
    p(doc, "Setelah gambar diperoleh, aplikasi menampilkan indikator proses dan "
           "memanggil OcrService. ML Kit dijalankan dengan script Latin di "
           "perangkat, seperti pada Kode 4.2.")
    code_block(doc, "Kode 4.2 Inisialisasi OCR di perangkat",
               [
                   "final _rec = TextRecognizer(",
                   "  script: TextRecognitionScript.latin);",
                   "",
                   "final res = await _rec.processImage(",
                   "  InputImage.fromFilePath(path));",
               ])
    p(doc, "Baris hasil OCR diurutkan berdasarkan posisi vertikal, lalu "
           "digabung per baris visual dan diurutkan horizontal. Hasilnya "
           "berupa daftar teks yang menyerupai baris struk, kemudian diurai "
           "oleh parseReceiptRows.")

    doc.add_heading("4.1.2 Penanganan Format Struk", level=3)
    p(doc, "Parser struk menangani beberapa variasi format yang umum ditemukan:")
    for text in [
        "Jumlah di belakang nama, misalnya INDOMIE 5x @ 3.100 15.500.",
        "Harga satuan dengan tanda @ dan total pada kolom kanan.",
        "Nomor urut di depan nama menu, misalnya 1. Nasi Goreng.",
        "Baris header seperti TOTAL ITEM, SUBTOTAL, dan TOTAL AKHIR yang tidak "
        "boleh dianggap menu.",
        "Diskon, voucher, pajak, dan biaya layanan dalam bentuk persen maupun "
        "nominal.",
        "Baris total tanpa nominal yang tidak menghentikan pembacaan struk.",
    ]:
        bullet(doc, text)
    p(doc, "Pengurutan ulang baris berdasarkan koordinat merupakan bagian "
           "penting karena ML Kit tidak selalu membaca teks dari kiri ke kanan "
           "dalam satu blok.")

    doc.add_heading("4.1.3 Pengujian", level=3)
    p(doc, "Pengujian fitur dilakukan dengan unit test parser dan pengujian "
           "manual pada perangkat Android. Skenario dan hasilnya disajikan pada "
           "Tabel 4.1.")
    table(
        doc,
        "Tabel 4.1 Skenario pengujian fitur scan struk",
        ["No", "Skenario", "Hasil yang diharapkan", "Status"],
        [
            ["1", "Scan struk dari kamera", "Menu masuk ke daftar", "Berhasil"],
            ["2", "Scan struk dari galeri", "Menu masuk ke daftar", "Berhasil"],
            ["3", "Format 5x @ 3.100", "Qty dan harga satuan benar", "Berhasil"],
            ["4", "Header TOTAL ITEM / SUBTOTAL", "Tidak menjadi menu", "Berhasil"],
            ["5", "Pajak dan layanan nominal", "Nominal dipakai persis", "Berhasil"],
            ["6", "Foto buram atau bukan struk", "Pesan error, tidak crash", "Berhasil"],
        ],
        widths=[1.2, 5.2, 5.8, 2.2],
    )

    doc.add_heading("4.1.4 Dokumentasi Antarmuka", level=3)
    p(doc, "Sisipkan tangkapan layar berikut pada bagian ini. Nomor gambar "
           "dapat disesuaikan dengan format laporan Anda.")
    figure(doc, "Gambar 4.1", "Tombol Scan struk pada Beranda",
           "Ambil tangkapan layar Beranda dengan tombol Scan struk terlihat.")
    figure(doc, "Gambar 4.2", "Pilihan sumber gambar struk",
           "Ambil bottom sheet Scan struk yang berisi pilihan Ambil foto dan "
           "Pilih dari galeri.")
    figure(doc, "Gambar 4.3", "Kamera perangkat saat memotret struk",
           "Ambil tampilan kamera bawaan Android saat digunakan.")
    figure(doc, "Gambar 4.4", "Indikator proses membaca struk",
           "Ambil tampilan saat indikator OCR berjalan.")
    figure(doc, "Gambar 4.5", "Daftar menu hasil pemindaian",
           "Ambil layar Peserta yang menampilkan menu hasil scan beserta harga.")
    figure(doc, "Gambar 4.6", "Perbandingan foto struk dan hasil OCR",
           "Gabungkan foto struk asli di kiri dan hasil scan di kanan. Beri "
           "label Input dan Hasil OCR. Gambar ini paling penting sebagai bukti.")
    figure(doc, "Gambar 4.7", "Contoh format jumlah dan harga satuan",
           "Gunakan struk berformat 5x @ 3.100 lalu tunjukkan hasil parsing-nya.")
    figure(doc, "Gambar 4.8", "Pesan kegagalan membaca struk",
           "Ambil pesan Menu tidak terbaca saat gambar tidak valid.")

    doc.add_heading("4.2 Monetisasi Aplikasi", level=2)
    doc.add_heading("4.2.1 Implementasi Iklan AdMob", level=3)
    p(doc, "Iklan menggunakan paket google_mobile_ads versi 9.2.0 dengan format "
           "interstitial. SDK diinisialisasi saat aplikasi dibuka, lalu satu "
           "iklan dipreload di latar belakang agar tidak memperlambat pengguna.")
    p(doc, "Frekuensi iklan dibatasi satu kali per tagihan. Setiap tagihan "
           "memiliki billId unik yang dicatat pada himpunan. Jika billId sudah "
           "pernah ditampilkan, iklan tidak dimunculkan lagi. Kode 4.3 "
           "menunjukkan logika tersebut.")
    code_block(doc, "Kode 4.3 Pembatasan iklan satu kali per tagihan",
               [
                   "bool shouldShow(String billId, {bool? premiumUser}) {",
                   "  final isPremium = premiumUser ?? premium.isPremium;",
                   "  if (isPremium) return false;",
                   "  return !_shown.contains(billId);",
                   "}",
               ])
    p(doc, "Iklan ditampilkan sebelum berpindah dari layar Pajak dan Biaya ke "
           "layar Hasil. Jika iklan gagal dimuat, aplikasi tetap melanjutkan "
           "alur sehingga pengguna tidak terhambat. Pengguna Premium melewati "
           "iklan sepenuhnya.")

    doc.add_heading("4.2.2 Implementasi Paywall", level=3)
    p(doc, "Paywall menampilkan tiga paket dengan harga yang berbeda serta "
           "daftar manfaat Premium. Paket tahunan diberi penanda Paling hemat "
           "dan paket lifetime diberi penanda Sekali bayar. Pengguna dapat "
           "memilih paket lalu menekan tombol pembelian.")
    p(doc, "Status Premium disimpan pada PremiumController. Batas menu paket "
           "Gratis didefinisikan sebagai konstanta yang digunakan bersama oleh "
           "layar Peserta, paywall, dan pengujian, seperti pada Kode 4.4.")
    code_block(doc, "Kode 4.4 Batas menu paket Gratis",
               [
                   "const int freeMenuLimit = 8;",
                   "",
                   "bool canAddMenuItem(int menuCount, {required bool premium})",
                   "    => premium || menuCount < freeMenuLimit;",
               ])

    doc.add_heading("4.2.3 Simulasi Pembelian dan Pengujian Dua Kondisi", level=3)
    p(doc, "Pada build debug, pembelian disimulasikan secara lokal. Pengembang "
           "dapat mengaktifkan Premium dari menu Profil, Mode pengembangan, "
           "Premium (dev), atau melalui paywall. Status Premium disimpan di "
           "memori sehingga aplikasi kembali ke paket Gratis setelah ditutup, "
           "kecuali diaktifkan lagi. Mekanisme ini memungkinkan pengujian "
           "kondisi Gratis dan Premium secara bergantian tanpa transaksi nyata.")

    doc.add_heading("4.2.4 Pengujian", level=3)
    p(doc, "Skenario pengujian monetisasi disajikan pada Tabel 4.2.")
    table(
        doc,
        "Tabel 4.2 Skenario pengujian monetisasi",
        ["No", "Skenario", "Hasil yang diharapkan", "Status"],
        [
            ["1", "Menambah menu ke-9 pada paket Gratis",
             "Banner batas muncul dan tombol Lanjut tertahan", "Berhasil"],
            ["2", "Menekan Bagikan atau Salin pada paket Gratis",
             "Paywall terbuka dengan alasan penguncian", "Berhasil"],
            ["3", "Lanjut dari layar Pajak pada paket Gratis",
             "Iklan interstitial muncul satu kali", "Berhasil"],
            ["4", "Membuka tagihan yang sama untuk kedua kali",
             "Iklan tidak muncul lagi", "Berhasil"],
            ["5", "Mengaktifkan Premium (dev)",
             "Iklan dilewati dan batas menu hilang", "Berhasil"],
            ["6", "Menonaktifkan Premium atau menutup aplikasi",
             "Kembali ke kondisi Gratis", "Berhasil"],
        ],
        widths=[1.2, 5.2, 5.8, 2.2],
    )
    p(doc, "Pengujian unit juga mencakup perhitungan batas menu, alokasi "
           "pembayaran, parser struk, dan alur antarmuka. Hasil keseluruhan "
           "dibahas pada subbab 4.3.")

    doc.add_heading("4.2.5 Dokumentasi Antarmuka", level=3)
    figure(doc, "Gambar 4.9", "Halaman paywall dengan tiga paket",
           "Ambil layar Split The Bill Premium yang menampilkan paket Bulanan, "
           "Tahunan, dan Lifetime beserta harga.")
    figure(doc, "Gambar 4.10", "Peringatan batas paket Gratis",
           "Ambil banner Batas paket Gratis saat menu melebihi 8 baris.")
    figure(doc, "Gambar 4.11", "Tombol Lanjut tertahan pada paket Gratis",
           "Ambil tampilan saat tombol Lanjut tidak dapat ditekan karena batas "
           "menu.")
    figure(doc, "Gambar 4.12", "Layar Hasil pada paket Gratis",
           "Ambil layar Hasil dengan ikon kunci pada tombol Bagikan dan teks "
           "Bagikan dan salin aktif di paket Premium.")
    figure(doc, "Gambar 4.13", "Paywall muncul dari tombol Bagikan",
           "Ambil paywall yang terbuka saat tombol Bagikan ditekan.")
    figure(doc, "Gambar 4.14", "Iklan interstitial sebelum halaman Hasil",
           "Ambil iklan uji AdMob yang muncul setelah menekan Lanjut dari layar "
           "Pajak.")
    figure(doc, "Gambar 4.15", "Profil dengan Premium aktif",
           "Ambil Profil setelah Premium (dev) diaktifkan.")
    figure(doc, "Gambar 4.16", "Layar Hasil pada paket Premium",
           "Ambil layar Hasil dengan tombol Bagikan tanpa ikon kunci.")
    figure(doc, "Gambar 4.17", "Profil kembali ke paket Gratis",
           "Ambil Profil setelah Premium dinonaktifkan atau aplikasi dibuka "
           "ulang.")

    doc.add_heading("4.3 Hasil Pengujian Perangkat Lunak", level=2)
    p(doc, "Pemeriksaan kualitas dilakukan dengan tiga langkah: analisis kode "
           "statis, pengujian otomatis, dan pembangunan paket aplikasi. Hasilnya "
           "disajikan pada Tabel 4.3.")
    table(
        doc,
        "Tabel 4.3 Hasil pemeriksaan perangkat lunak",
        ["Pemeriksaan", "Perintah", "Hasil"],
        [
            ["Analisis kode", "flutter analyze", "Tidak ada masalah"],
            ["Pengujian otomatis", "flutter test", "40 tes lulus"],
            ["Pembangunan aplikasi", "flutter build apk --debug", "Berhasil"],
        ],
        widths=[3.6, 6.0, 4.4],
    )
    p(doc, "Pengujian otomatis mencakup perhitungan pembagian tagihan, alokasi "
           "selisih pembulatan, parser struk, batas menu, penguncian fitur "
           "berbagi, serta alur iklan pada antarmuka.")

    doc.add_heading("4.4 Batasan Implementasi", level=2)
    for text in [
        "Iklan yang ditampilkan merupakan iklan uji resmi AdMob, bukan iklan "
        "produksi, sehingga kreatif yang muncul selalu sama.",
        "Pembelian Premium masih disimulasikan secara lokal dan belum "
        "memproses transaksi melalui Google Play Billing.",
        "Harga paket masih ditulis statis di aplikasi dan belum diambil dari "
        "Play Store.",
        "Status Premium belum terikat ke akun sehingga belum otomatis berlaku "
        "di perangkat lain.",
        "Iklan memerlukan akses ke domain Google Ads. DNS yang memblokir iklan "
        "seperti AdGuard DNS akan membuat iklan gagal dimuat, meskipun aplikasi "
        "tetap berjalan normal.",
    ]:
        bullet(doc, text)

    # ---------------- BAB V ----------------
    doc.add_heading("BAB V PENUTUP", level=1)

    doc.add_heading("5.1 Kesimpulan", level=2)
    for text in [
        "Integrasi fitur perangkat mobile berupa kamera dan OCR berhasil "
        "memindai struk belanja dan mengubahnya menjadi daftar menu secara "
        "otomatis tanpa mengunggah foto ke server.",
        "Monetisasi freemium berhasil diterapkan melalui iklan interstitial "
        "sekali per tagihan dan paywall tiga paket dengan pembatasan yang jelas "
        "antara Gratis dan Premium.",
        "Kedua kondisi, Gratis dan Premium, dapat disimulasikan oleh pengembang "
        "sehingga seluruh pembatasan dapat diuji.",
        "Kualitas implementasi didukung 40 pengujian otomatis yang lulus, "
        "analisis kode yang bersih, dan keberhasilan pembangunan aplikasi.",
    ]:
        bullet(doc, text, numbered=True)

    doc.add_heading("5.2 Saran", level=2)
    for text in [
        "Mengganti unit iklan uji dengan unit produksi dan mendaftarkan "
        "aplikasi ke AdMob sebelum rilis.",
        "Menghubungkan Google Play Billing melalui RevenueCat agar pembelian "
        "dan pemulihan entitlement berlaku lintas perangkat.",
        "Menambahkan pengujian pada beberapa merek perangkat dan variasi struk "
        "yang lebih luas.",
        "Menyesuaikan teks paywall agar seluruh manfaat yang ditampilkan sesuai "
        "dengan fitur yang benar-benar dibatasi.",
    ]:
        bullet(doc, text, numbered=True)

    # ---------------- Daftar pustaka ----------------
    doc.add_heading("DAFTAR PUSTAKA", level=1)
    references = [
        "Flutter Team. (2026). Flutter documentation. https://docs.flutter.dev",
        "Google. (2026). ML Kit Text Recognition v2. "
        "https://developers.google.com/ml-kit/vision/text-recognition/v2",
        "Google. (2026). Google Mobile Ads SDK for Flutter. "
        "https://pub.dev/packages/google_mobile_ads",
        "Google. (2026). AdMob interstitial ads. "
        "https://developers.google.com/admob/android/interstitial",
        "Flutter Team. (2026). image_picker. "
        "https://pub.dev/packages/image_picker",
        "RevenueCat. (2026). RevenueCat documentation. "
        "https://www.revenuecat.com/docs",
        "Google. (2026). Firebase documentation. https://firebase.google.com/docs",
    ]
    for ref in references:
        par = doc.add_paragraph()
        par.paragraph_format.left_indent = Cm(1)
        par.paragraph_format.first_line_indent = Cm(-1)
        par.paragraph_format.space_after = Pt(6)
        run = par.add_run(ref)
        run.font.name = FONT
        run.font.size = Pt(12)

    # ---------------- Lampiran ----------------
    doc.add_heading("LAMPIRAN A - DAFTAR DEPENDENSI", level=1)
    table(
        doc,
        "Tabel A.1 Dependensi pada pubspec.yaml",
        ["Paket", "Versi", "Kegunaan"],
        [
            ["image_picker", "1.1.2", "Kamera dan galeri"],
            ["google_mlkit_text_recognition", "0.13.1", "OCR struk"],
            ["google_mobile_ads", "9.2.0", "Iklan interstitial"],
            ["shared_preferences", "2.5.6", "Riwayat dan draf lokal"],
            ["firebase_core", "5.1.0", "Inisialisasi Firebase"],
            ["firebase_auth", "7.0.1", "Login Google"],
            ["cloud_firestore", "7.1.0", "Sinkronisasi riwayat"],
            ["google_sign_in", "6.2.1", "Login Google native"],
            ["share_plus", "10.1.4", "Berbagi hasil"],
            ["google_fonts", "6.2.1", "Tipografi"],
        ],
        widths=[5.6, 2.6, 5.8],
    )

    doc.add_heading("LAMPIRAN B - DAFTAR GAMBAR YANG PERLU DIAMBIL", level=1)
    p(doc, "Tabel berikut merangkum gambar yang perlu disisipkan beserta bukti "
           "yang dihasilkan. Kolom Status dapat diisi setelah gambar diambil.")
    rows = []
    figure_list = [
        ("4.1", "Tombol Scan struk di Beranda", "Akses fitur dari alur utama"),
        ("4.2", "Pilihan sumber gambar", "Integrasi kamera dan galeri"),
        ("4.3", "Kamera perangkat", "Perangkat memakai kamera"),
        ("4.4", "Indikator OCR", "Proses pembacaan berjalan"),
        ("4.5", "Daftar menu hasil scan", "Hasil OCR menjadi data menu"),
        ("4.6", "Foto struk dan hasil OCR", "Kesesuaian input dan output"),
        ("4.7", "Format qty dan harga satuan", "Parser menangani format khusus"),
        ("4.8", "Pesan kegagalan", "Validasi dan penanganan error"),
        ("4.9", "Paywall tiga paket", "Desain monetisasi"),
        ("4.10", "Banner batas paket Gratis", "Pembatasan gratis berjalan"),
        ("4.11", "Tombol Lanjut tertahan", "Pembatasan diterapkan"),
        ("4.12", "Hasil versi Gratis", "Fitur bagikan terkunci"),
        ("4.13", "Paywall dari tombol Bagikan", "Alur konversi"),
        ("4.14", "Iklan interstitial", "Monetisasi iklan berjalan"),
        ("4.15", "Profil Premium aktif", "Kondisi berbayar"),
        ("4.16", "Hasil versi Premium", "Perbedaan perilaku"),
        ("4.17", "Profil kembali Gratis", "Dua kondisi dapat diuji"),
    ]
    for number, title, proof in figure_list:
        rows.append([number, title, proof, "..."])
    table(
        doc,
        "Tabel B.1 Daftar gambar dan bukti",
        ["No", "Gambar", "Yang dibuktikan", "Status"],
        rows,
        widths=[1.3, 5.2, 5.5, 2.0],
        size=10,
    )

    doc.add_heading("LAMPIRAN C - CATATAN PENGISIAN", level=1)
    p(doc, "Bagian ini hanya panduan dan sebaiknya dihapus sebelum laporan "
           "dikumpulkan.")
    for text in [
        "Isi nama, NIM, kelas, mata kuliah, dosen, program studi, dan "
        "universitas pada halaman judul.",
        "Ganti setiap kotak placeholder dengan tangkapan layar dari perangkat.",
        "Setelah gambar dimasukkan, klik kanan pada daftar isi lalu pilih "
        "Update Field agar nomor halaman sesuai.",
        "Gunakan build debug agar iklan uji tampil. Build release belum "
        "menampilkan iklan.",
        "Matikan Private DNS yang memblokir iklan, misalnya AdGuard DNS, saat "
        "mengambil gambar iklan.",
        "Jangan mengklaim pembelian sebagai transaksi nyata. Tulis bahwa "
        "pembelian masih simulasi lokal.",
        "Teks paywall menampilkan manfaat sinkronisasi riwayat, sedangkan pada "
        "kode saat ini sinkronisasi tersedia untuk semua pengguna yang login. "
        "Sesuaikan kalimat di laporan atau ubah teks paywall agar konsisten.",
    ]:
        bullet(doc, text)

    doc.add_paragraph()
    p(doc, "Akhir dokumen.", align=WD_ALIGN_PARAGRAPH.CENTER, italic=True,
      size=10, color=RGBColor(0x77, 0x77, 0x77))

    doc.save(OUT)
    print(f"Berhasil membuat: {OUT}")


if __name__ == "__main__":
    build()
