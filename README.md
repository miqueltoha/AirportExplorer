# Airport Explorer

Aplicación iOS desarrollada como prueba técnica para buscar aeropuertos, consultar su información y visualizar su ubicación en un mapa.

El proyecto demuestra separación por capas, concurrencia con Swift Concurrency, cancelación de tareas, caché temporal y tests unitarios.

## API pública

La aplicación utiliza el endpoint público de autocompletado de [Travelpayouts](https://autocomplete.travelpayouts.com/places2).

- No requiere API key.
- Permite buscar por ciudad, nombre de aeropuerto o código IATA.
- La respuesta de red se transforma de DTO a modelos de dominio antes de llegar a la interfaz.

## Requisitos

- Xcode con soporte para Swift 6.
- iOS 17.6 o posterior.
- Conexión a internet para realizar búsquedas no almacenadas en caché.

El proyecto no utiliza dependencias externas.

## Ejecución

1. Clonar el repositorio:

   ```bash
   git clone https://github.com/miqueltoha/AirportExplorer.git
   ```

2. Abrir `AirportExplorer.xcodeproj` con Xcode.
3. Seleccionar un simulador o dispositivo con iOS 17.6 o posterior.
4. Ejecutar el esquema `AirportExplorer`.

Para ejecutar los tests, utilizar **Product > Test** en Xcode o pulsar `Cmd + U`.

## Funcionalidades

- Búsqueda de aeropuertos con un debounce de 350 milisegundos.
- Lista de resultados con nombre, ciudad, país y código IATA.
- Cancelación de la búsqueda anterior al modificar la consulta.
- Protección frente a respuestas obsoletas que lleguen fuera de orden.
- Pantalla de detalle con información del aeropuerto, coordenadas y mapa.
- Estados de carga, resultados vacíos y error con opción de reintento.
- Compatibilidad con VoiceOver y Dynamic Type.

## Arquitectura

El código está organizado por responsabilidades:

```text
AirportExplorer
├── Data
│   ├── Cache
│   ├── DTOs
│   ├── Mappers
│   ├── Network
│   └── Repositories
├── Domain
│   ├── Entities
│   ├── Repositories
│   └── UseCases
├── Presentation
│   └── Search
└── UI
    ├── Detail
    └── Search
```

- **Data:** acceso a red, DTO, mapeo, caché e implementación del repositorio.
- **Domain:** entidades, contrato del repositorio y caso de uso de búsqueda.
- **Presentation:** estado de pantalla y lógica del `AirportSearchViewModel`.
- **UI:** vistas SwiftUI de búsqueda, resultados y detalle.

Las dependencias se crean en `AirportExplorerApp`, que actúa como composition root.

## Concurrencia y cancelación

`AirportSearchViewModel` está aislado en `MainActor` y utiliza una `Task` para cada búsqueda.

Cuando cambia la consulta:

1. Se cancela la tarea anterior.
2. Se espera el debounce.
3. Se comprueba la cancelación antes y después de acceder al repositorio.
4. Antes de actualizar la interfaz se verifica que la consulta siga siendo la actual.

La petición de `URLSession` participa en la cancelación cooperativa. La comprobación adicional de la consulta evita que una respuesta antigua pueda reemplazar resultados más recientes.

## Caché

`AirportSearchCache` es un `actor` que protege el estado mutable compartido.

- Almacena resultados en memoria por consulta normalizada.
- Utiliza un TTL de 180 segundos.
- Devuelve una entrada válida sin efectuar una llamada de red.
- Elimina las entradas expiradas y permite que el repositorio vuelva a consultar la API.
- Recibe un proveedor de fecha inyectable para probar la expiración sin esperas reales.

La caché en disco no se implementa porque no es necesaria para el alcance de la prueba.

## Tests

Los tests están escritos con Swift Testing:

- **Domain:** normalización de la consulta, consulta vacía y propagación de errores mediante un repositorio mock.
- **Data:** cache hit, expiración, separación por consulta y estrategia del repositorio.
- **Presentation:** estados de carga, éxito, vacío y error, cancelación del debounce y prevención de resultados obsoletos.

La suite actual contiene 13 tests unitarios, además de los tests UI generados por el proyecto.

## Decisiones principales

- SwiftUI y Observation para una interfaz declarativa con `@Observable`.
- Swift Concurrency mediante `async/await`, `Task`, `MainActor` y actores.
- Protocolos en Domain para invertir la dependencia respecto a Data y facilitar los mocks.
- Inyección de dependencias explícita, sin incorporar un contenedor externo.
- Estados de presentación modelados con un enum para representar de forma exhaustiva idle, loading, results, empty y failure.
- MapKit se limita a la pantalla de detalle y no forma parte del modelo de dominio.

## Posibles mejoras

Fuera del alcance actual se podrían añadir persistencia de caché en disco, localización de los textos y una suite de tests UI específica para los flujos principales.
