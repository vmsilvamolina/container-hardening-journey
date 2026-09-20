# hardening-journey

API mínima en Node.js + Express que se usa para mostrar, paso a paso, cómo endurecer una imagen de contenedor.

## Correr localmente

```bash
npm ci
npm test
npm start
curl localhost:3000/health
```

## Endpoints

| Método | Ruta      | Descripción              |
|--------|-----------|--------------------------|
| GET    | `/`       | Nombre y mensaje         |
| GET    | `/health` | Estado y uptime (en s)   |
