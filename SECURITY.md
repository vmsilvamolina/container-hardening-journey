# Política de seguridad

## Versiones soportadas

Solo se mantiene la rama `main`. La imagen se reconstruye semanalmente con las bases actualizadas por Dependabot.

## Reportar una vulnerabilidad

**No abras un issue público.** Usá *Private vulnerability reporting* del repositorio: <https://github.com/vmsilvamolina/container-hardening-journey/security/advisories/new> (Security → Report a vulnerability).

Incluí:

- descripción e impacto,
- pasos para reproducir,
- versión, tag o digest de imagen afectado.

Plazos orientativos: acuse de recibo en 3 días hábiles y evaluación inicial en 10.

## Verificar una imagen

```bash
cosign verify --key cosign.pub --insecure-ignore-tlog <registry>/hardening-journey@sha256:<digest>
```

`--insecure-ignore-tlog` hace falta porque en este lab las firmas no se publican en Rekor (ver `docs/07-signing.md`).
