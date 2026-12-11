# Guia de Usabilidade e Funcionalidades — Cofre de Senhas

Manual prático completo explicando **como usar o aplicativo no dia a dia**, **todas as funcionalidades disponíveis** e **como as camadas de segurança e privacidade funcionam** no celular e no navegador.

---

## 1. Visão Geral

O **Cofre de Senhas** foi projetado para uso pessoal **100% offline**, unindo navegação rápida no celular com proteção real dos seus dados:

- **Zero servidores externos:** nada sai do seu aparelho; o app não depende de internet nem cria conta na nuvem.
- **Zero-Knowledge (Conhecimento Zero):** somente quem possui a **senha-mestra** consegue abrir o cofre ou ler um backup.
- **Proteção em tempo real:** o aplicativo tranca sozinho ao ser minimizado ou após inatividade, bloqueia prints de tela no Android e limpa senhas copiadas da área de transferência automaticamente.

---

## 2. Primeiro Acesso (Criando seu Cofre)

Na primeira vez que você abre o aplicativo:

1. Digite sua **Nova senha-mestra** (mínimo de **8 caracteres**).
   - Acompanhe a barra **Força** logo abaixo do campo (*Fraca*, *Média*, *Forte* ou *Excelente*) e a estimativa em bits.
   - Dica prática: frases longas combinando letras maiúsculas, minúsculas, números e símbolos são fáceis de lembrar e muito difíceis de adivinhar.
2. Repita a mesma senha no campo **Confirmar senha-mestra** (use o ícone de olho 👁️ se quiser conferir o que digitou).
3. Toque em **Criar cofre protegido**.

> **Importante:** por segurança, a sua senha-mestra nunca é salva em texto aberto e não existe "recuperação por e-mail". Guarde-a bem! Caso um dia esqueça a senha e queira começar do zero, a tela de login possui o botão **"Esqueci a senha (apagar e criar novo cofre)"**, que exige confirmação antes de limpar o aparelho.

---

## 3. Desbloqueio e Proteção contra Tentativas

Sempre que o aplicativo é aberto (ou após ser trancado):

1. Digite sua **Senha-mestra** e toque em **Desbloquear**.
2. **Proteção anti-força bruta automática:** se alguém tentar adivinhar sua senha e errar **5 vezes seguidas**, o cofre bloqueia novas tentativas temporariamente:
   - **5º erro:** bloqueio de **30 segundos**
   - **6º erro:** bloqueio de **60 segundos**
   - **7º erro em diante:** bloqueio de **120 segundos**
   - *(Fechar e abrir o aplicativo não burla esse tempo; ao acertar a senha, a contagem é zerada.)*

---

## 4. Navegação na Tela Principal

Com o cofre aberto, você encontra tudo em uma única tela pensada para uso com uma mão no celular:

### Barra Superior
- **Contador de registros:** mostra quantas credenciais estão guardadas e protegidas no momento.
- **Ícone ✨ (Gerador de senhas):** abre o gerador avulso para criar e copiar uma senha forte rapidamente.
- **Ícone 🔒 (Trancar cofre agora):** tranca o cofre imediatamente com um toque e limpa os dados abertos da memória.
- **Menu `⋮` (Mais opções):**
  - **Backup criptografado** (exportar e importar)
  - **Trocar senha-mestra**
  - **Auto-bloqueio** (ajustar o tempo de inatividade)

### Busca e Filtros Rápidos
- **Barra de busca:** filtra instantaneamente enquanto você digita pelo **nome do serviço**, **login/usuário**, **categoria** ou **notas**.
- **Filtros por chips horizontais:**
  - **Favoritos (⭐):** exibe apenas os acessos que você marcou com estrela.
  - **Categorias:** *Geral*, *Trabalho*, *Bancos*, *E-mail*, *Redes Sociais* e *Pessoal*.

---

## 5. Cadastrando, Consultando e Editando Senhas

### Adicionar uma nova credencial
1. Toque no botão **+ Nova senha** no canto inferior direito.
2. Preencha os dados:
   - **Título / Serviço \*:** nome fácil de achar (ex.: *GitHub*, *Banco Principal*, *E-mail Pessoal*).
   - **Favorito (⭐):** toque na estrela no topo do formulário se quiser acesso rápido.
   - **Categoria:** escolha uma das 6 categorias para organizar visualmente.
   - **Login / Usuário / E-mail \*:** seu identificador naquele serviço.
   - **Senha \*:** digite manualmente **ou** toque no ícone ✨ dentro do próprio campo para abrir o **Gerador Seguro** e preencher uma senha forte com um toque.
   - **URL / Site (opcional):** endereço do serviço.
   - **Notas seguras (opcional):** observações extras (ex.: perguntas de segurança, códigos reserva, PIN).
3. Toque em **Salvar criptografado**.

### Consultar, copiar, editar ou excluir
1. Toque sobre qualquer item da lista para expandir o cartão:
   - **Login:** toque no ícone 📋 ao lado para copiar seu usuário/e-mail.
   - **Senha:** fica oculta por padrão (`••••••••••••`).
     - Toque em 👁️ para revelar ou ocultar a senha na tela.
     - Toque em 📋 para copiar a senha sem nem precisar revelá-la na tela.
   - **Editar:** abre o mesmo formulário preenchido para atualizar qualquer campo e toca em **Atualizar**.
   - **Excluir:** pede confirmação antes de apagar definitivamente o registro do cofre.

> **Auto-limpeza da Área de Transferência (30s):** sempre que você copia uma senha, o aplicativo agenda uma limpeza automática. Após **30 segundos**, se aquela senha ainda estiver na área de transferência do celular, ela é apagada automaticamente para evitar que outros apps leiam o que você copiou.

---

## 6. Gerador de Senhas Fortes (✨)

Acessível tanto na barra superior quanto dentro do cadastro/edição de credenciais:

- **Comprimento ajustável:** de **8 a 48 caracteres** pelo controle deslizante (padrão: `18`).
- **Conjuntos personalizáveis:**
  - Letras minúsculas (`a-z`)
  - Letras maiúsculas (`A-Z`)
  - Números (`0-9`)
  - Símbolos (`!@#$%&*...`)
- **Evitar caracteres ambíguos (`0, O, l, 1, I`):** ativado por padrão — evita confusão visual quando você precisar digitar a senha manualmente em outro aparelho (como TV, computador do trabalho ou caixa eletrônico).
- **Medidor de força ao vivo:** calcula a força e os bits de entropia a cada alteração ou toque no botão de atualizar 🔄.

---

## 7. Segurança Automática no Celular

Você não precisa lembrar de trancar o cofre toda vez — ele protege você sozinho em três frentes:

1. **Bloqueio ao minimizar o app:** no celular, assim que você aperta o botão *Home*, troca para outro aplicativo ou bloqueia a tela do aparelho, o cofre **tranca imediatamente** e limpa os dados descriptografados da memória RAM.
2. **Bloqueio por inatividade:** se o app ficar aberto e parado sem nenhum toque na tela, ele tranca sozinho após o tempo escolhido em `⋮` → **Auto-bloqueio** (**1, 2, 5 ou 10 minutos** — padrão de **2 minutos**).
3. **Bloqueio de captura de tela (Android):** a janela do app impede **prints de tela (screenshots)**, gravações de tela e oculta o conteúdo do cofre na visualização de aplicativos recentes do Android.

---

## 8. Backup Criptografado (Salvar Cópia ou Trocar de Celular)

Como o cofre funciona 100% offline no seu aparelho, a função de **Backup Criptografado** (`⋮` → **Backup criptografado**) garante que você nunca perca suas senhas se trocar ou perder o celular.

### Como exportar um backup seguro
1. Abra `⋮` → **Backup criptografado** → aba **Exportar**.
2. Defina uma **Senha de proteção do backup** (mínimo de 8 caracteres — você precisará dessa senha quando for restaurar).
3. Toque em **Gerar backup criptografado**.
4. Toque em **Copiar JSON criptografado** e salve esse texto onde preferir (em um arquivo `.json`, no seu Google Drive, ou envie para o seu próprio e-mail).
   - *Mesmo que alguém veja esse arquivo, nenhuma senha nem login aparece em texto aberto: tudo está cifrado.*

### Como importar / restaurar um backup
1. No novo aparelho (ou após reinstalar), crie/abra seu cofre e vá em `⋮` → **Backup criptografado** → aba **Importar**.
2. Cole o texto completo do JSON criptografado no primeiro campo.
3. Digite a **mesma senha** que você usou quando gerou aquele backup.
4. Escolha o modo de restauração:
   - **Desmarcado (padrão):** **mescla** o backup com as senhas que já estiverem no cofre atual.
   - **Marcado ("Substituir todas as senhas atuais"):** substitui a lista atual inteira pela lista do backup.
5. Toque em **Validar e importar**.

---

## 9. Trocar a Senha-Mestra

Se quiser mudar a senha principal do seu cofre a qualquer momento:

1. Com o cofre aberto, toque em `⋮` → **Trocar senha-mestra**.
2. Informe a **Senha-mestra atual**.
3. Digite a **Nova senha-mestra** (8+ caracteres, conferindo o medidor de força) e confirme.
4. Toque em **Atualizar chave** — o aplicativo valida sua senha atual e re-criptografa todas as credenciais com a nova chave automaticamente.

---

## 10. Resumo de Boas Práticas

- **Faça um backup criptografado** sempre que adicionar senhas importantes e guarde-o fora do celular (ex.: nuvem pessoal ou computador).
- **Use o gerador integrado** para criar uma senha única e exclusiva para cada site ou aplicativo.
- **Mantenha o auto-bloqueio em 1 ou 2 minutos** para máxima proteção caso deixe o celular destravado sobre a mesa.
