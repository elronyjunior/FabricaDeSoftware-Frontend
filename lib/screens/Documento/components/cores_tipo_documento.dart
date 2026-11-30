import 'package:fabrica_software_app/models/codigo_fonte.dart' show ehTipoCodigoFonte;
import 'package:fabrica_software_app/screens/Gerenciar_Projetos/Styles/style_projetos.dart';
import 'package:flutter/material.dart';

/// Cor da tag de cada tipo de documento (aba Artefatos do projeto e modal
/// "Gerar Código com IA"). Usada pela [TagTipoDocumento], que é a TagIdv da
/// IDV: a própria cor com fundo translúcido (funciona no claro e no escuro).
Color corDoTipoDocumento(String tipo) {
  if (ehTipoCodigoFonte(tipo)) return StyleProjetos.laranja;
  if (tipo.contains('Arquitetura')) return const Color(0xFF2563EB);
  if (tipo.contains('Requisitos')) return const Color(0xFF7C3AED);
  if (tipo.contains('API')) return const Color(0xFFD97706);
  if (tipo.contains('Casos')) return const Color(0xFF2E8B57);
  return StyleProjetos.textoSecundario;
}
