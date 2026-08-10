#!/usr/bin/env python3
"""Posta um comentário no Jira com as evidências embutidas inline (não só no painel de anexos).

Uso:
    jira_evidence_comment.py DEVX-123 comentario.md evidencias/*.png evidencias/*.txt
    jira_evidence_comment.py --dry-run DEVX-123 comentario.md evidencias/*   # imprime o ADF, não posta

Precisa de JIRA_HOST, JIRA_EMAIL e JIRA_API_TOKEN no ambiente.

Por que existe: a API v3 de comentário só aceita ADF, e um nó `media` de imagem
exige o UUID do media store — o id numérico do anexo é recusado com
ATTACHMENT_VALIDATION_ERROR. O UUID só aparece no redirect 303 de
/attachment/content/<id>. Errar isso rende ou um 400 ou, pior, um comentário que
retorna 201 e renderiza "Can only create thumbnail" (é o que acontece ao apelar
para um nó media do tipo `external`).
"""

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


def _auth_header():
    import base64

    for var in ("JIRA_HOST", "JIRA_EMAIL", "JIRA_API_TOKEN"):
        if not os.environ.get(var):
            sys.exit(f"erro: {var} não está no ambiente")
    raw = f"{os.environ['JIRA_EMAIL']}:{os.environ['JIRA_API_TOKEN']}".encode()
    return "Basic " + base64.b64encode(raw).decode()


def _request(url, *, method="GET", data=None, headers=None, redirect=True):
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Authorization", _auth_header())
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
    host = os.environ["JIRA_HOST"]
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
    host = os.environ["JIRA_HOST"]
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

    host = os.environ["JIRA_HOST"]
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
    print("selfcheck ok")


if __name__ == "__main__":
    if "--selfcheck" in sys.argv:
        _selfcheck()
    else:
        main(sys.argv)
