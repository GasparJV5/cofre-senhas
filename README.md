Cofre de Senhas
Aplicação web local para gerenciamento de senhas, desenvolvida com foco em uso pessoal, navegação simples e armazenamento local no dispositivo.
> Projeto desenvolvido para um colaborador da empresa, a pedido do próprio colaborador, para **uso pessoal** e individual.
---
Objetivo
O sistema foi criado para permitir o cadastro e a consulta de credenciais de forma prática em ambiente local, com interface simples para uso em celular ou computador.
Funcionalidades principais
Autenticação por senha de acesso do cofre;
Cadastro de nova senha com:
nome;
login;
senha;
Listagem de senhas salvas;
Busca por nome;
Visualização de detalhes ao clicar no item salvo;
Ações por registro:
ver senha;
copiar senha;
excluir senha;
Exportação de backup;
Importação de backup para recuperação de dados.
---
Tecnologias utilizadas
HTML5 — estrutura da aplicação;
CSS3 — estilização da interface;
JavaScript (Vanilla JS) — lógica da aplicação e manipulação do armazenamento local;
Manifest JSON — base para comportamento de app web instalável;
Service Worker — estrutura inicial para funcionamento como aplicação web progressiva (PWA), conforme a versão implementada.
---
Metodologias e abordagens aplicadas
1. MVP (Minimum Viable Product)
O projeto foi desenvolvido inicialmente como um MVP, priorizando rapidez na entrega, simplicidade de uso e resolução da necessidade principal do usuário.
2. Desenvolvimento incremental
A construção foi feita por etapas, com evolução gradual das funcionalidades:
estrutura inicial;
autenticação básica;
cadastro e consulta de senhas;
melhoria de usabilidade;
backup e restauração.
3. Design centrado no usuário
A interface foi ajustada com foco em facilidade de uso, especialmente em dispositivos móveis, reduzindo poluição visual e simplificando o fluxo de navegação.
4. Armazenamento local
Os dados são armazenados localmente no navegador/dispositivo, evitando dependência de banco de dados externo ou infraestrutura de servidor tradicional.
---
Estrutura do projeto
```bash
.
├── index.html
├── style.css
├── app.js
├── manifest.json
└── service-worker.js
```
---
Como executar
Opção 1 — Navegador no computador
Abra o arquivo `index.html` em um navegador compatível.
Opção 2 — Uso no celular com servidor local
Para melhor compatibilidade em dispositivos móveis, recomenda-se utilizar um servidor HTTP local.
Fluxo recomendado:
colocar os arquivos do projeto em uma pasta no dispositivo;
iniciar um servidor HTTP local;
abrir o link gerado no navegador;
utilizar normalmente o cofre.
---
Fluxo de uso
Abrir o cofre;
Informar a senha de acesso;
Escolher entre:
Adicionar nova senha;
Senhas salvas;
Após adicionar uma nova senha, realizar backup;
Em caso de necessidade, usar a função de importação para restaurar os dados.
---
Segurança e observações
O sistema foi pensado para uso pessoal;
Os dados ficam armazenados localmente no dispositivo;
Não há envio automático de informações para serviços externos;
O usuário deve manter controle sobre o dispositivo utilizado;
Recomenda-se realizar backup sempre após inclusão ou alteração de dados relevantes.
Pontos de atenção
Se os dados do navegador forem limpos, as informações locais podem ser perdidas;
O backup deve ser guardado com cuidado;
Esta solução não substitui um gerenciador corporativo de segredos ou credenciais.
---
Governança de dados e boas práticas
Mesmo sendo um projeto de uso pessoal, foram considerados princípios importantes de segurança e organização da informação:
minimização de exposição de dados;
armazenamento local;
controle pelo usuário;
possibilidade de recuperação por backup.
Observação sobre LGPD
Este projeto foi desenvolvido para uso pessoal, sem finalidade de tratamento massivo de dados ou disponibilização pública. Ainda assim, foram observadas boas práticas de proteção e redução de exposição de informações sensíveis.
---
Possíveis evoluções futuras
criptografia local dos dados;
troca dinâmica da senha de acesso;
geração de APK/app instalável;
melhoria do mecanismo de backup;
autenticação adicional;
interface ainda mais otimizada para mobile.
---
Autor
Desenvolvido por João Victor Viana Oliveira Silva.
