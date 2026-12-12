/// Informasi motif: BUKAN hasil prediksi model, hanya tabel pencarian
/// berdasarkan nama kelas. Verifikasi isinya sebelum dikutip di jurnal.
class MotifInfo {
  final String nama;
  final String daerah;
  final String deskripsi;
  const MotifInfo(this.nama, this.daerah, this.deskripsi);
}

const Map<String, MotifInfo> kMotifInfo = {
  'bali': MotifInfo('Batik Bali', 'Bali',
      'Batik bercorak khas Bali yang memuat ornamen alam dan budaya setempat.'),
  'betawi': MotifInfo('Batik Betawi', 'DKI Jakarta',
      'Batik khas Jakarta dengan ciri masyarakat Betawi, sering berwarna cerah seperti merah.'),
  'cendrawasih': MotifInfo('Batik Cendrawasih', 'Papua',
      'Motif dengan tokoh utama burung cendrawasih, kerap dilengkapi ornamen dan alat musik khas Papua.'),
  'dayak': MotifInfo('Batik Dayak', 'Kalimantan',
      'Motif bernuansa budaya Dayak dari Kalimantan.'),
  'geblek_renteng': MotifInfo('Batik Geblek Renteng', 'Kulon Progo, DI Yogyakarta',
      'Terinspirasi makanan geblek dari singkong yang berbentuk angka delapan; ikon Kabupaten Kulon Progo.'),
  'ikat_celup': MotifInfo('Ikat Celup', 'Berbagai daerah',
      'Pola hasil teknik ikat dan celup (jumputan); bukan motif dari satu daerah tertentu.'),
  'insang': MotifInfo('Batik Insang', 'Pontianak, Kalimantan Barat',
      'Motif bergaya insang ikan yang dikenal sebagai batik khas Pontianak.'),
  'kawung': MotifInfo('Batik Kawung', 'Yogyakarta, Jawa',
      'Pola bulatan atau lingkaran yang berulang; salah satu motif klasik Jawa.'),
  'lasem': MotifInfo('Batik Lasem', 'Lasem, Rembang, Jawa Tengah',
      'Batik pesisir dengan perpaduan pengaruh budaya Tionghoa dan Jawa.'),
  'megamendung': MotifInfo('Batik Megamendung', 'Cirebon, Jawa Barat',
      'Motif awan dengan gradasi warna; melambangkan kesabaran dan pengendalian amarah.'),
  'pala': MotifInfo('Batik Pala', 'Maluku',
      'Motif buah pala, rempah khas Maluku; melambangkan keindahan hidup dalam kerukunan.'),
  'parang': MotifInfo('Batik Parang', 'Yogyakarta dan Surakarta, Jawa',
      'Motif diagonal klasik yang berulang; salah satu motif batik tertua di Jawa.'),
  'poleng': MotifInfo('Kain Poleng', 'Bali',
      'Pola kotak-kotak hitam putih yang lazim dijumpai di Bali.'),
  'sekar_jagad': MotifInfo('Batik Sekar Jagad', 'Jawa',
      'Perpaduan beragam motif dalam satu kain; "sekar jagad" berarti bunga dunia.'),
  'tambal': MotifInfo('Batik Tambal', 'Yogyakarta, Jawa',
      'Tampak seperti potongan kain yang ditambal; bermakna menambal hal yang rusak.'),
};

String _titleCase(String s) => s
    .split('_')
    .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
    .join(' ');

MotifInfo infoFor(String label) =>
    kMotifInfo[label] ??
    MotifInfo(_titleCase(label), 'Belum tersedia', 'Informasi motif ini belum ditambahkan.');
