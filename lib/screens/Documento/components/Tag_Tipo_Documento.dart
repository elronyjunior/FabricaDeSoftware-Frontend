// ignore_for_file: file_names

import 'package:fabrica_software_app/Widgets/Modal_de_criacao/components/idv_formulario.dart';
import 'package:fabrica_software_app/screens/Documento/components/cores_tipo_documento.dart';
import 'package:flutter/material.dart';

export 'package:fabrica_software_app/screens/Documento/components/cores_tipo_documento.dart';

/// Tag do tipo de documento: a [TagIdv] da IDV com a cor do tipo.
class TagTipoDocumento extends StatelessWidget {
  final String tipo;

  const TagTipoDocumento({super.key, required this.tipo});

  @override
  Widget build(BuildContext context) => TagIdv(texto: tipo, cor: corDoTipoDocumento(tipo));
}
