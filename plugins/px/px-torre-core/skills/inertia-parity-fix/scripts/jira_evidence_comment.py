#!/usr/bin/env python3
"""Posta um comentário no Jira com as evidências embutidas inline (não só no painel de anexos).

Uso:
    jira_evidence_comment.py DEVX-123 comentario.md evidencias/*.png evidencias/*.txt
    jira_evidence_comment.py --dry-run DEVX-123 comentario.md evidencias/*   # imprime o ADF, não posta

Credenciais no ambiente: JIRA_HOST (ou JIRA_URL) + JIRA_EMAIL (ou JIRA_USERNAME) +
JIRA_API_TOKEN. Com --dry-run nenhuma delas é necessária.

Por que existe: a API v3 de comentário só aceita ADF, e um nó `media` de imagem
exige o UUID do media store — o id numérico do anexo é recusado com
ATTACHMENT_VALIDATION_ERROR. O UUID só aparece no redirect 303 de
/attachment/content/<id>. Errar isso rende ou um 400 ou, pior, um comentário que
retorna 201 e renderiza "Can only create thumbnail" (é o que acontece ao apelar
para um nó media do tipo `external`).
"""

import base64
import json
import mimetypes
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
import uuid as uuidlib

MEDIA_UUID_RE = re.compile(r"/file/([0-9a-f-]{36})/")


def _creds():
    """(host, valor do header Authorization).

    Aceita tanto os nomes originais quanto os que o ambiente do px expõe de fato:
    JIRA_URL no lugar de JIRA_HOST (esquema e barra final saem) e JIRA_USERNAME no
    lugar de JIRA_EMAIL. Falha aqui é legível de propósito — quem chama isto no topo
    de main() troca um KeyError no meio do upload por uma linha que diz o que falta.
    """
    host = os.environ.get("JIRA_HOST") or re.sub(
        r"^https?://|/+$", "", os.environ.get("JIRA_URL", ""))
    email = os.environ.get("JIRA_EMAIL") or os.environ.get("JIRA_USERNAME", "")
    token = os.environ.get("JIRA_API_TOKEN", "")
    missing = [names for names, value in (
        ("JIRA_HOST ou JIRA_URL", host),
        ("JIRA_EMAIL ou JIRA_USERNAME", email),
        ("JIRA_API_TOKEN", token),
    ) if not value]
    if missing:
        sys.exit("erro: falta no ambiente: " + ", ".join(missing))
    return host, "Basic " + base64.b64encode(f"{email}:{token}".encode()).decode()


def _request(url, *, method="GET", data=None, headers=None, redirect=True):
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", _creds()[1])
    for k, v in (headers or {}).items():
        req.add_header(k, v)
    opener = urllib.request.build_opener()
    if not redirect:
        class _NoRedirect(urllib.request.HTTPRedirectHandler):
            def redirect_request(self, *a, **kw):
                return None

        opener = urllib.request.build_opener(_NoRedirect)
    try:
        with opener.open(req) as r:
            return r.status, r.read(), dict(r.headers)
    except urllib.error.HTTPError as e:
        return e.code, e.read(), dict(e.headers)


def upload(ticket, path):
    """Sobe um arquivo e devolve (attachment_id, filename). Falha alto — um upload
    silenciosamente perdido vira comentário citando prova que não está lá."""
    host = _creds()[0]
    name = os.path.basename(path)
    ctype = mimetypes.guess_type(name)[0] or "application/octet-stream"
    boundary = uuidlib.uuid4().hex
    with open(path, "rb") as f:
        payload = f.read()
    body = b"".join([
        f'--{boundary}\r\nContent-Disposition: form-data; name="file"; filename="{name}"\r\n'
        f"Content-Type: {ctype}\r\n\r\n".encode(),
        payload,
        f"\r\n--{boundary}--\r\n".encode(),
    ])
    status, out, _ = _request(
        f"https://{host}/rest/api/3/issue/{ticket}/attachments",
        method="POST",
        data=body,
        # sem este header o Jira devolve 404, não 403 — parece "ticket não existe"
        headers={"X-Atlassian-Token": "no-check",
                 "Content-Type": f"multipart/form-data; boundary={boundary}"},
    )
    if status != 200:
        sys.exit(f"erro: upload de {name} falhou com HTTP {status}: {out[:200]!r}")
    return str(json.loads(out)[0]["id"]), name


def media_uuid(attachment_id):
    """O UUID do media store só existe no Location do 303 de /attachment/content/<id>."""
    host = _creds()[0]
    status, _, headers = _request(
        f"https://{host}/rest/api/3/attachment/content/{attachment_id}", redirect=False
    )
    loc = headers.get("Location") or headers.get("location") or ""
    m = MEDIA_UUID_RE.search(loc)
    if not m:
        sys.exit(f"erro: não achei o UUID de media para o anexo {attachment_id} (HTTP {status})")
    return m.group(1)


# --- markdown mínimo -> ADF -------------------------------------------------
# Só o que o registro de comentário do Jira usa de fato (ver skill jira-communication):
# parágrafos, **negrito**, listas com "- " e links. Sem heading, sem tabela — se o
# comentário precisa disso, ele está técnico demais para o Jira e pertence ao PR.
INLINE_RE = re.compile(r"(\*\*.+?\*\*|\[[^\]]+\]\([^)]+\)|https?://\S+)")


def _inline(text):
    out = []
    for part in INLINE_RE.split(text):
        if not part:
            continue
        if part.startswith("**") and part.endswith("**") and len(part) > 4:
            out.append({"type": "text", "text": part[2:-2],
                        "marks": [{"type": "strong"}]})
        elif part.startswith("[") and "](" in part:
            label, _, href = part[1:-1].partition("](")
            out.append({"type": "text", "text": label,
                        "marks": [{"type": "link", "attrs": {"href": href}}]})
        elif part.startswith("http"):
            out.append({"type": "text", "text": part,
                        "marks": [{"type": "link", "attrs": {"href": part}}]})
        else:
            out.append({"type": "text", "text": part})
    return out or [{"type": "text", "text": " "}]


def md_to_adf(md):
    nodes, bullets = [], []

    def flush():
        if bullets:
            nodes.append({"type": "bulletList", "content": [
                {"type": "listItem", "content": [
                    {"type": "paragraph", "content": _inline(b)}]} for b in bullets]})
            bullets.clear()

    for line in md.splitlines():
        s = line.strip()
        if s.startswith(("- ", "* ")):
            bullets.append(s[2:])
        elif not s:
            flush()
        else:
            flush()
            nodes.append({"type": "paragraph", "content": _inline(s)})
    flush()
    return nodes


def media_node(uid, filename):
    return {"type": "mediaSingle", "attrs": {"layout": "center"}, "content": [
        {"type": "media", "attrs": {"type": "file", "id": uid,
                                    # o atributo é obrigatório; o valor não é validado
                                    "collection": "jira-issue-attachments",
                                    "alt": filename}}]}


def main(argv):
    dry = "--dry-run" in argv
    argv = [a for a in argv if a != "--dry-run"]
    if len(argv) < 3:
        sys.exit(__doc__)
    ticket, md_path, files = argv[1], argv[2], argv[3:]
    if not dry:
        _creds()  # antes de abrir arquivo: credencial faltando é erro de ambiente, não de anexo

    body = md_to_adf(open(md_path, encoding="utf-8").read())
    images, others = [], []
    for path in files:
        if not os.path.isfile(path):
            sys.exit(f"erro: {path} não existe")
        (images if (mimetypes.guess_type(path)[0] or "").startswith("image/")
         else others).append(path)

    if dry:
        body += [media_node("<uuid>", os.path.basename(p)) for p in images]
    else:
        for path in images:
            att_id, name = upload(ticket, path)
            body.append(media_node(media_uuid(att_id), name))
            print(f"  anexado inline: {name} (attachment {att_id})")
        for path in others:
            att_id, name = upload(ticket, path)
            print(f"  anexado no painel: {name} (attachment {att_id})")

    doc = {"body": {"type": "doc", "version": 1, "content": body}}
    if dry:
        print(json.dumps(doc, indent=2, ensure_ascii=False))
        return

    host = _creds()[0]
    status, out, _ = _request(
        f"https://{host}/rest/api/3/issue/{ticket}/comment", method="POST",
        data=json.dumps(doc).encode(), headers={"Content-Type": "application/json"})
    if status != 201:
        sys.exit(f"erro: comentário falhou com HTTP {status}: {out[:300]!r}")
    cid = json.loads(out)["id"]
    print(f"  comentário {cid}: https://{host}/browse/{ticket}?focusedCommentId={cid}")


def _selfcheck():
    adf = md_to_adf("Ajuste **aplicado** ✅\n\n- item um\n- veja [o PR](http://x.test)\n")
    assert [n["type"] for n in adf] == ["paragraph", "bulletList"], adf
    assert adf[0]["content"][1]["marks"] == [{"type": "strong"}]
    link = adf[1]["content"][1]["content"][0]["content"][1]
    assert link["marks"][0]["attrs"]["href"] == "http://x.test", link
    assert MEDIA_UUID_RE.search(
        "https://api.media.atlassian.com/file/7a662b7a-c37f-402e-8d3a-3abd8004e820/binary?token=x"
    ).group(1) == "7a662b7a-c37f-402e-8d3a-3abd8004e820"

    saved = dict(os.environ)
    try:
        for var in ("JIRA_HOST", "JIRA_URL", "JIRA_EMAIL", "JIRA_USERNAME", "JIRA_API_TOKEN"):
            os.environ.pop(var, None)
        try:
            _creds()
        except SystemExit as e:
            for accepted in ("JIRA_HOST ou JIRA_URL", "JIRA_EMAIL ou JIRA_USERNAME", "JIRA_API_TOKEN"):
                assert accepted in str(e), (accepted, str(e))
        else:
            raise AssertionError("_creds() passou com o ambiente vazio")

        # o .md não existe: se a credencial for checada antes, sai SystemExit; se for
        # checada depois, sai FileNotFoundError e este selfcheck estoura — que é o ponto
        try:
            main(["prog", "DEVX-1", "/nao/existe/comentario.md"])
        except SystemExit as e:
            assert "falta no ambiente" in str(e), str(e)
        else:
            raise AssertionError("main() seguiu sem credencial")

        os.environ.update(JIRA_URL="https://motoristapx.atlassian.net/",
                          JIRA_USERNAME="a@b.c", JIRA_API_TOKEN="t")
        host, auth = _creds()
        assert host == "motoristapx.atlassian.net", host
        assert base64.b64decode(auth.split()[1]).decode() == "a@b.c:t", auth

        os.environ["JIRA_HOST"] = "outro.atlassian.net"
        assert _creds()[0] == "outro.atlassian.net", _creds()

        del os.environ["JIRA_API_TOKEN"]
        try:
            _creds()
        except SystemExit as e:
            assert "JIRA_API_TOKEN" in str(e) and "JIRA_HOST" not in str(e), str(e)
        else:
            raise AssertionError("_creds() passou sem token")
    finally:
        os.environ.clear()
        os.environ.update(saved)

    print("selfcheck ok")


if __name__ == "__main__":
    if "--selfcheck" in sys.argv:
        _selfcheck()
    else:
        main(sys.argv)
