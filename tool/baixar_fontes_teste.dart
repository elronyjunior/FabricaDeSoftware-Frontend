// Baixa as fontes que os testes de tela usam (Inter e RobotoMono, do
// Google Fonts) para .dart_tool/fontes_teste. Sem elas, o teste de
// responsividade e o de hover dos cards são pulados, porque o tamanho dos
// textos muda e os estouros de layout não aparecem.
//
// Uso (local ou no CI):  dart run tool/baixar_fontes_teste.dart
//
// Os nomes são os hashes que o google_fonts usa na URL
// https://fonts.gstatic.com/s/a/<hash>.ttf (fontes com licença OFL).
import 'dart:io';

const _pasta = '.dart_tool/fontes_teste';

const _hashes = [
  '0707339daafe005a4f25ffb35c018208ac02f1c35b14405773f36d88a9aad07e',
  '0e6e7a16caca2f42fb4966bf550abe48a84dc8de32d326797c8c03e6357c0133',
  '15b294b67f2f8bbc04d990023ef4aec66502b87dc9040d84abe5f896ccb693de',
  '177d819b8ba335a1bf59f59e34a53d679c0f755166f8afd396ade32048b36bbf',
  '2337920eef2532d7ee1b86c084df8282c26c5d02be5f2ab0d019eb4b32aacdc8',
  '2f71241c7ea4c844055ff35acbeba8cab989e938551cbaa2d2adb7cbcc8d8ded',
  '334bb2c51aeba5f566abac8d03a7e75ab3234d6926b52e92a85dc704129258b5',
  '36201b34de0f9164edaadfa3854a84e0e4e6184588a03e775ef0ac0a24783139',
  '36a36ff7ac46dc2aeceac3a80a87a67e7b844b8fc936699259aac8fba9bcf734',
  '3cd6f4b8ba5f447fafc30130d8c3277aa2f6b5ba5a7c23706ddb78394733a7cf',
  '45c45339ebd8a59b3fc2b1570f504590bb38c546a73d4fc5a98c3f113a0cedb6',
  '4777918f2e0d08fc113e3ee2759623d3bb44feb7434b6432b8fcab21ddad9c85',
  '4fbc12952c229be983a58502c92fc6bcde626d86d490cc71d980de52e5e975b1',
  '54baeda3df34bf23cfdbdb1a5f162649b8c1ef120944956e9947df76748a384d',
  '63e70a90afce275e05c817eb2ffffadc2e2daf1073d6cea50181c0f8dc89b6cc',
  '6693e9456a6412291b6ef0b72b5db1f562392e7f75a7e1665235c48687925d14',
  '66fb0366a5fd5462019e22f6ae0a30741dc8f27c0474ff3901dab196212bc956',
  '6af943899936fd3fd15a5889db4a384cec311c9bfe33d74bcfd3e0ae56f1b1d1',
  '73bc8efc8111f9ef7909f0d2fbfe8052cd2342f5a84946633ec03e47d887173b',
  '76121a34a606cc8a0e1ef5a47d2b9ba9678c41f5c852d63eb28f62069373bfad',
  '8641cf8fd5e04d0f94062395a2d1ab1ba5467831af690069e8f3ea0efe640d70',
  '8add2d7b1ee8fca607961238f84c1bd980f5e817cb19d45b70f62b1f6399c25c',
  '9f84b48a486d84347767cb5ece2e783df7ebe8125afad8766bbf2e37a1d6f229',
  'a87b13dcc6b25a8b0aae8f6bafa9937b25a7f8cf964234077d09c71e4d9324c2',
  'c5261dd4a04dd4db44151b40873e9c3e4b430e8c24fe1c644096299eaa02a055',
  'c75c21ddc0cad53a5651e0cbb4a0184d71f0b72d05405d2e4121f637479da64e',
  'cf34025c1822d7ccfe8836913810b34a92a3c41417a24c9aa5bac8dd717e08ea',
  'd892b18d080d1200aa41ea8851da84dd8c24c33843d491fa034ac57b16f22973',
  'e5337853143e2863cc03cc02bcb8f9ae538ffcfb7b839e54825631133b5e66b1',
  'ebf63e7eba6963dbe2020d1eb047760d6af1388cfda2bb14a3f2f8cc72427478',
  'faadce56c40af2eceb8c364613d8d5d987fe1ec50974af0c4be0a76c0b2a5992',
  'fe328c08d828298532dac394416685cb4cd6d16dfc3d95e943e13f2683c40aee',
];

Future<void> main() async {
  final pasta = Directory(_pasta)..createSync(recursive: true);
  final cliente = HttpClient();
  var baixadas = 0;
  var falhas = 0;
  for (final hash in _hashes) {
    final arquivo = File('${pasta.path}/$hash.ttf');
    if (arquivo.existsSync() && arquivo.lengthSync() > 0) continue;
    try {
      final pedido = await cliente
          .getUrl(Uri.parse('https://fonts.gstatic.com/s/a/$hash.ttf'));
      final resposta = await pedido.close();
      if (resposta.statusCode != 200) {
        stderr.writeln('Falhou ($hash): HTTP ${resposta.statusCode}');
        falhas++;
        await resposta.drain<void>();
        continue;
      }
      final bytes = await resposta.fold<List<int>>(<int>[], (a, b) => a..addAll(b));
      await arquivo.writeAsBytes(bytes);
      baixadas++;
    } catch (e) {
      stderr.writeln('Falhou ($hash): $e');
      falhas++;
    }
  }
  cliente.close();
  stdout.writeln('Fontes de teste: $baixadas baixadas, '
      '${_hashes.length - baixadas - falhas} já existiam, $falhas falhas.');
  if (falhas > 0) exit(1);
}
