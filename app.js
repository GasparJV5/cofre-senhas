const CHAVE_STORAGE = "cofre_marcos";
const SENHA_MASTER = "marcos";

let dados = [];
let indiceExpandido = null;
let senhaVisivel = {};

// Elementos
const telaLogin = document.getElementById("tela-login");
const telaHome = document.getElementById("tela-home");
const telaAdicionar = document.getElementById("tela-adicionar");
const telaSalvas = document.getElementById("tela-salvas");

const inputSenhaMaster = document.getElementById("senhaMaster");
const btnEntrar = document.getElementById("btnEntrar");

const btnIrAdicionar = document.getElementById("btnIrAdicionar");
const btnIrSalvas = document.getElementById("btnIrSalvas");

const formSenha = document.getElementById("formSenha");
const inputNome = document.getElementById("nome");
const inputLoginUser = document.getElementById("loginUser");
const inputSenha = document.getElementById("senha");

const btnVoltarAdd = document.getElementById("btnVoltarAdd");
const btnVoltarLista = document.getElementById("btnVoltarLista");

const inputBusca = document.getElementById("busca");
const listaSenhas = document.getElementById("listaSenhas");

// Inicialização
carregarDados();

// Eventos
btnEntrar.addEventListener("click", entrar);
inputSenhaMaster.addEventListener("keydown", (e) => {
  if (e.key === "Enter") {
    entrar();
  }
});

btnIrAdicionar.addEventListener("click", () => {
  limparFormulario();
  mostrarTela("adicionar");
});

btnIrSalvas.addEventListener("click", () => {
  mostrarTela("salvas");
  renderizarLista();
});

btnVoltarAdd.addEventListener("click", () => {
  mostrarTela("home");
});

btnVoltarLista.addEventListener("click", () => {
  mostrarTela("home");
});

formSenha.addEventListener("submit", (e) => {
  e.preventDefault();
  salvarSenha();
});

inputBusca.addEventListener("input", renderizarLista);

// Funções principais
function entrar() {
  const valor = inputSenhaMaster.value.trim();

  if (valor === SENHA_MASTER) {
    inputSenhaMaster.value = "";
    mostrarTela("home");
    return;
  }

  alert("Senha incorreta.");
}

function mostrarTela(nomeTela) {
  telaLogin.classList.add("hidden");
  telaHome.classList.add("hidden");
  telaAdicionar.classList.add("hidden");
  telaSalvas.classList.add("hidden");

  if (nomeTela === "login") telaLogin.classList.remove("hidden");
  if (nomeTela === "home") telaHome.classList.remove("hidden");
  if (nomeTela === "adicionar") telaAdicionar.classList.remove("hidden");
  if (nomeTela === "salvas") telaSalvas.classList.remove("hidden");
}

function salvarSenha() {
  const nome = inputNome.value.trim();
  const login = inputLoginUser.value.trim();
  const senha = inputSenha.value.trim();

  if (!nome || !login || !senha) {
    alert("Preencha todos os campos.");
    return;
  }

  dados.push({
    id: gerarId(),
    nome,
    login,
    senha
  });

  salvarDados();
  limparFormulario();

  alert("Senha salva com sucesso!");
  mostrarTela("home");
}

function limparFormulario() {
  formSenha.reset();
}

function carregarDados() {
  const bruto = localStorage.getItem(CHAVE_STORAGE);

  if (!bruto) {
    dados = [];
    return;
  }

  try {
    const convertido = JSON.parse(bruto);
    dados = Array.isArray(convertido) ? convertido : [];
  } catch (erro) {
    console.error("Erro ao carregar dados:", erro);
    dados = [];
  }
}

function salvarDados() {
  localStorage.setItem(CHAVE_STORAGE, JSON.stringify(dados));
}

function gerarId() {
  return Date.now().toString() + Math.random().toString(16).slice(2);
}

// Lista / Busca / Expansão
function renderizarLista() {
  const termo = inputBusca.value.trim().toLowerCase();
  listaSenhas.innerHTML = "";

  const filtrados = dados.filter((item) =>
    item.nome.toLowerCase().includes(termo)
  );

  if (filtrados.length === 0) {
    const vazio = document.createElement("div");
    vazio.className = "vazio";
    vazio.textContent = termo
      ? "Nenhuma senha encontrada."
      : "Nenhuma senha salva ainda.";
    listaSenhas.appendChild(vazio);
    return;
  }

  filtrados.forEach((item) => {
    const originalIndex = dados.findIndex((d) => d.id === item.id);
    const card = criarItemSenha(item, originalIndex);
    listaSenhas.appendChild(card);
  });
}

function criarItemSenha(item, index) {
  const wrapper = document.createElement("div");
  wrapper.className = "item-senha";

  const botaoNome = document.createElement("button");
  botaoNome.className = "item-nome";
  botaoNome.type = "button";
  botaoNome.textContent = item.nome;
  botaoNome.addEventListener("click", () => toggleDetalhe(index));

  wrapper.appendChild(botaoNome);

  if (indiceExpandido === index) {
    const detalhe = document.createElement("div");
    detalhe.className = "item-detalhe";

    const linhaLogin = document.createElement("div");
    linhaLogin.className = "linha-info";
    linhaLogin.innerHTML = `<strong>Login:</strong> `;
    const spanLogin = document.createElement("span");
    spanLogin.textContent = item.login;
    linhaLogin.appendChild(spanLogin);

    const linhaSenha = document.createElement("div");
    linhaSenha.className = "linha-info";
    linhaSenha.innerHTML = `<strong>Senha:</strong> `;
    const spanSenha = document.createElement("span");
    spanSenha.className = !senhaVisivel[index] ? "senha-oculta" : "";
    spanSenha.textContent = senhaVisivel[index] ? item.senha : "••••••••";
    linhaSenha.appendChild(spanSenha);

    const acoes = document.createElement("div");
    acoes.className = "acoes";

    const btnVer = document.createElement("button");
    btnVer.className = "btn-ver";
    btnVer.type = "button";
    btnVer.textContent = senhaVisivel[index] ? "Ocultar" : "Ver senha";
    btnVer.addEventListener("click", () => toggleVerSenha(index));

    const btnCopiar = document.createElement("button");
    btnCopiar.className = "btn-copiar";
    btnCopiar.type = "button";
    btnCopiar.textContent = "Copiar";
    btnCopiar.addEventListener("click", () => copiarSenha(index));

    const btnExcluir = document.createElement("button");
    btnExcluir.className = "btn-excluir";
    btnExcluir.type = "button";
    btnExcluir.textContent = "Excluir";
    btnExcluir.addEventListener("click", () => excluirSenha(index));

    acoes.appendChild(btnVer);
    acoes.appendChild(btnCopiar);
    acoes.appendChild(btnExcluir);

    detalhe.appendChild(linhaLogin);
    detalhe.appendChild(linhaSenha);
    detalhe.appendChild(acoes);

    wrapper.appendChild(detalhe);
  }

  return wrapper;
}

function toggleDetalhe(index) {
  if (indiceExpandido === index) {
    indiceExpandido = null;
  } else {
    indiceExpandido = index;
  }

  renderizarLista();
}

function toggleVerSenha(index) {
  senhaVisivel[index] = !senhaVisivel[index];
  renderizarLista();
}

async function copiarSenha(index) {
  const item = dados[index];
  if (!item) return;

  try {
    await navigator.clipboard.writeText(item.senha);
    alert("Senha copiada!");
  } catch (erro) {
    console.error("Erro ao copiar:", erro);
    alert("Não foi possível copiar a senha.");
  }
}

function excluirSenha(index) {
  const item = dados[index];
  if (!item) return;

  const confirmar = confirm(`Excluir a senha "${item.nome}"?`);
  if (!confirmar) return;

  dados.splice(index, 1);
  delete senhaVisivel[index];

  indiceExpandido = null;
  salvarDados();
  renderizarLista();
}
if ("serviceWorker" in navigator) {
  window.addEventListener("load", () => {
    navigator.serviceWorker.register("./service-worker.js")
      .catch((erro) => console.error("Erro ao registrar service worker:", erro));
  });
}
// EXPORTAR BACKUP
function exportarBackup() {
  const dadosStr = JSON.stringify(dados, null, 2);
  const blob = new Blob([dadosStr], { type: "application/json" });

  const url = URL.createObjectURL(blob);

  const a = document.createElement("a");
  a.href = url;
  a.download = "backup_cofre.json";

  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);

  URL.revokeObjectURL(url);
}


// IMPORTAR BACKUP
function importarBackup(event) {
  const arquivo = event.target.files[0];

  if (!arquivo) return;

  const reader = new FileReader();

  reader.onload = function (e) {
    try {
      const conteudo = JSON.parse(e.target.result);

      if (!Array.isArray(conteudo)) {
        alert("Arquivo inválido.");
        return;
      }

      const confirmar = confirm("Isso vai substituir todas as senhas atuais. Continuar?");
      if (!confirmar) return;

      dados = conteudo;
      localStorage.setItem(CHAVE_STORAGE, JSON.stringify(dados));

      alert("Backup restaurado!");
      renderizarLista();
    } catch (erro) {
      alert("Erro ao importar arquivo.");
    }
  };

  reader.readAsText(arquivo);
}

function abrirImport() {
  document.getElementById("importFile").click();
}