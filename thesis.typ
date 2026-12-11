#import "@preview/merman:0.7.0": mermaid
#import "template.typ": ai-declaration-section

#set heading(numbering: none)
#set text(lang: "hu")

= Összefoglaló

Az egyetem körüli hírek, határidők és a kollégium eseményeinek követése gyakori probléma a hallgatók számára, mivel ezek az információk különböző weboldalakon, emailekben és chatekben vannak szétszórva. A szakdolgozatomban egy StartSCH nevű alkalmazást mutatok be, amit már több mint két éve fejlesztek, és képes automatikusan összegyűjteni a híreket és eseményeket különböző egyetemi és kollégiumi forrásokból, majd azokat egy egységes felületen prezentálja, és lehetővé teszi, hogy a felhasználók a számukra érdekes témákat kövessék, és email vagy push értesítést kaphassanak róluk.

A StartSCH egy ASP.NET Core monolit alkalmazás, ami Blazort, Entity Framework Core-t és PostgreSQL-t vagy SQLite-ot használ. Dolgozatomban bemutatom a Blazor különböző renderelési módjainak előnyeit és hátrányait, és példákon keresztül mutatom meg, hogy mikor a legérdemesebb őket használni: statikus szerveroldali renderelés Lit webkomponensekkel és HTMX-szel kiegészítve a nyilvánosan elérhető oldalakon, interaktív szerveroldali renderelés az adminoldalakon és interaktív kliensoldali renderelés WebAssembly-vel a személyes naptárszerkesztőben. Továbbá bemutatok egy hibát az ASP.NET-ben, ami miatt nem működik a böngészők back/forward cache funkciója, lassítva az alkalmazást és rontva a felhasználói élményt, majd mutatok egy megoldást rá.

A külső oldalakkal való periodikus szinkronizáció ki- és bekapcsolható modulokon keresztül van implementálva, míg az értesítések megbízhatóságában és hatékony működésében egy saját fejlesztésű, SQL adatbázis-alapú üzenetsor segít, ami biztosítja az atomikus működést és különböző teljesítmény-optimalizációkat tesz lehetővé. A StartSCH a cross-site scripting sebezhetőségek elkerülése érdekében a külső oldalakról vagy a felhasználóktól származó tartalmakat csak HTML sanitization után jeleníti meg, centralizálja az autorizációs szabályokat, miközben lehetővé teszi azok beágyazását adatbázis-lekérdezésekbe, javítva azok teljesítményét. Emellett integrálva van az AuthSCH és a PéK szolgáltatásokkal OpenID Connect segítségével, tartalmaz egy saját, RFC 8305-alapú Happy Eyeballs implementációt a hibás IPv6 DNS hirdetések kezelésére, és védi a felhasználói adatokat azáltal, hogy a személyes naptárakat titkosítva tárolja. A projekt egyik fontos célja, hogy minél könnyebb legyen a fejlesztése, ennek érdekében klónozás után egyetlen paranccsal futtatható.

A StartSCH már másfél éve fut a `start.sch.bme.hu` címen, Kubernetesben, OpenTelemetry monitorozással. A statisztikák alapján stabil növekedést mutat, és több egyetemi és kollégiumi Google-keresésre is a találatok elején jelenik meg.

#set text(lang: "en")

= Abstract

Keeping track of university news, deadlines, and dormitory events is a common issue for students, as this information is spread across numerous websites, emails, and chats with no unified way to follow it. In this thesis I present StartSCH, a web application I have been developing over the last two years that automatically aggregates news and events from university and dormitory sources into a single platform, allowing students to follow only the topics they care about and receive email or browser push notifications.

StartSCH is built as a monolithic ASP.NET Core application using Blazor, Entity Framework Core, and PostgreSQL or SQLite. Because Blazor's interactive WebAssembly and server render modes have problematic tradeoffs, most apparent on unreliable connections, I evaluate Blazor's advantages and limitations and demonstrate all three of its render modes where each works best: static server-side rendering paired with Lit Web Components and HTMX for public pages requiring optimal performance, interactive server-side rendering for admin pages, and interactive WebAssembly for the personal calendar editor. I also show how ASP.NET's lack of support for browsers' back/forward cache slows down Blazor apps, and present a way to fix it.

Synchronization from external websites is implemented in independently toggleable modules running periodic jobs, while notifications are delivered with efficiency and reliability guaranteed by a custom database-backed background task queue supporting batching and atomic transactions. StartSCH protects against cross-site scripting attacks through HTML sanitization, centralizes authorization rules while having the ability to improve performance by inlining them into Entity Framework queries, integrates with AuthSCH and PéK via OpenID Connect, includes a custom RFC 8305 Happy Eyeballs implementation to handle broken IPv6 DNS advertisements, and protects user data by encrypting cached personal calendar data on disk using keys derived from the .ics URL. An important goal of the project is developer experience: new contributors can run a working local instance using a single command, without having to configure any external dependencies.

StartSCH has been running in production at `start.sch.bme.hu` on Kubernetes with OpenTelemetry monitoring for over a year and a half. Usage statistics show steady growth, with StartSCH ranking among the top results for university- and dormitory-related searches.

#set heading(numbering: "1.")

= Introduction

Keeping up with the myriad of information relevant to them is one of the hardest parts of a university student's life: information about university responsibilities, the various opportunities, and general news can become daunting and nearly impossible, as these are scattered across different websites, emails, and apps, and without a way to let the student decide on what they are interested in and when they want to be notified.

The Schönherz Dormitory I currently live in is famous for having a vibrant community with numerous interesting events happening throughout the semester, but with no simple way to keep track of them.

After experiencing these, I wanted to build an application that can solve them.

In this thesis I will showcase StartSCH, a project I have been working on for the last 2 years, that aims to create a website that helps students keep track of all kinds of information live, while giving them the necessary tools to customize it to their needs. It does this by providing a platform for news and events that is able to automatically synchronize content from any website a student might be interested in, organized into sources and categories, with options to receive notifications in the form of email or browser-based notifications.

#figure(
    image("assets/front_page.png"),
    caption: [
        The logged out front page of StartSCH, showing posts from vik.bme.hu.
    ]
)

In @section-technology I will give a brief overview of each of the languages, frameworks and other software used by the project, in @section-specification I will specify the requirements the app should fulfill, in @section-architecture I will give an overview of the app's architecture and its model, intended to represent the above information types, in @section-backend I will explain the features implemented by the server to synchronize data from other sites and to ensure reliable notification delivery, in @section-frontend I will showcase how the app is presented to the user with a focus on Blazor's features and user experience, in @section-security-and-reliability I will talk about the steps I took to ensure the app is secure and reliable even in unexpected scenarios, in @section-dx I will show how I made contributing to the project a breeze, and in @section-summary-and-results I will summarize the results of the project and my experience building it.

= Technology <section-technology>

StartSCH is built on the .NET platform, using ASP.NET Core, Entity Framework Core, C\# and frontend technologies such as Lit, HTMX and TypeScript. This chapter contains short overviews of these technologies.

== C\#, .NET and ASP.NET Core

C\# is a modern, object-oriented, type-safe language developed by Microsoft. I used .NET, a framework by Microsoft for building apps for platforms, such as the web, mobile, or desktop using C\#.

ASP.NET Core is a versatile and comprehensive web development framework for .NET, supporting the development of HTTP APIs, apps using the Model-View-Controller pattern, real-time apps or client-side single-page apps. It has all features required for web development built in, such as logging, metrics, configuration, authentication, authorization, dependency injection, JSON serialization, and supports HTTP versions 1 through 3 natively.

== Relational Database

StartSCH supports persisting its data in two different relational databases, with PostgreSQL being used in production, and SQLite being used in development.

=== PostgreSQL

PostgreSQL is a free and open source relational database system, supporting ACID (atomicity, consistency, isolation, durability) transactions through Multi-Version Concurrency Control (MVCC).

I chose Postgres as it's free, is supported by Entity Framework, has nearly complete support for the SQL standard, making it interchangeable with other systems, and is performant, being able to easily scale up to the roughly one-thousand concurrent users StartSCH is designed to serve.

=== SQLite

SQLite is a relational database system similar to Postgres, but instead of running as a standalone process, it's distributed as a library and runs inside the process of the app using it. Additionally, SQLite stores all of its data in just a single file, with a write-ahead log and shared memory file created while it's running. Both of these features make SQLite one of the easiest to use database systems.

As SQLite is also supported by Entity Framework and supports a similar flavor of SQL as PostgreSQL, it was a perfect complement to it, used in development environments, when convenience is more important than scalability.

=== Entity Framework Core

For data access, StartSCH uses Entity Framework Core (EF), the object-relational mapper (ORM) developed by Microsoft for .NET and C\#. EF allows defining data access in type-safe C\# code instead of SQL, making apps built on it more reliable and easier to extend and maintain.

== Blazor

Blazor is a frontend framework for ASP.NET Core, letting developers build web applications with all business logic and user interfaces defined in a mix of C\# and HTML. The core concept of Blazor are components, self-contained pieces of the user interface that are composable.

The benefits of developing with Blazor are that it lets developers keep using the same development environment that was used to build the backend of their website, being able to use the same language both for the backend and the frontend, and being able to share code between the frontend and the backend of an app.

The only major issue with Blazor is that it is not possible to create optimized apps for clients without a sufficiently reliable network connection. Developers can either choose Blazor WebAssembly, where loading nearly 10 megabytes of WebAssembly code and initializing the .NET runtime in the user's browser takes more than 3 seconds even in optimal conditions (1 Gb/s internet, stable \~10 ms ping, and a desktop computer) and tens of seconds on low-power devices or with an unreliable connection such as a train with spotty internet or they can choose server-side Blazor, where all user-initiated events have to travel through a SignalR WebSocket connection to the server to be processed before DOM updates are sent back, making the UI seem sluggish on a slower network.

While the recent addition of static server-side rendering support to Blazor can improve on these issues, it requires custom JavaScript code for client-side interactivity, which goes against the primary benefit of Blazor: being able to use a single programming language.

Even though these issues make Blazor unfit as a general answer for all web development needs, it can still be a worthwhile choice for a number of scenarios:

- WebAssembly-based apps can be used for creative apps, such as Figma, where a user spends a significant amount of time on the same page. In this case the additional features possible due to a better development experience can outweigh the slight hindrance to the user experience.
- Server-based apps are best for internal apps used inside a company's network, where network conditions are ideal. In this case, using server-side rendering can bring significant cost-savings and development velocity by not requiring a web API layer common in mobile or single-page (SPA) web apps.

I chose Blazor, as it has the best HTML templating syntax I have seen and its versatility combined with the power, performance, and reliability of ASP.NET makes it one of the best web development experiences.

For a deeper explanation of Blazor's different render modes and deeper examples on where these modes shine, see @section-frontend.

== Lit

Lit is a JavaScript library created by Google for simplifying the development of Web Components. It allows defining declarative components in vanilla JavaScript using JavaScript's template literals @mdn-template-literals feature, and thus does not require a compilation step at build time.

== TypeScript

TypeScript is a programming language that extends JavaScript with type annotations, making it possible to develop type-safe JavaScript applications. Before TypeScript can run in the browser, it has to be transpiled to JavaScript.

== Bun

Bun is a modern JavaScript all-in-one toolkit and one of the fastest JavaScript package managers.

#figure(
  image("assets/bun_install.png"),
  caption: [
    Image from bun.com comparing package installation speeds with other package managers, showing Bun being an order of magnitude faster with a warm cache @bun.
  ],
)

Bun is used in StartSCH to install packages from the NPM (Node Package Manager) registry and to transpile, minify, and bundle TypeScript and CSS.

== Web Push

Web Push API is a feature supported by web browsers that allows sending data to a user's browser even when the corresponding website is not open or when the browser is closed. Combined with the Notifications API, it can be used to send push notifications to users, to notify them about important updates.

While browser-based notifications are slightly less reliable than the ones sent from a native app, browser-based notifications are a common feature used by news websites, as they are more convenient to set up for the user and don't require maintaining a separate app.

== OpenID Connect

OpenID Connect (OIDC) is the protocol used when adding external log-in, such as "Sign in with Google" or "Sign in with Apple". StartSCH uses an OIDC provider called AuthSCH for user authentication.

== Production Deployment: Kubernetes

Kubernetes is an open-source container orchestration platform for automating the deployment, scaling, and management of containerized applications. The production version of StartSCH is deployed using Kubernetes. Below I'll explain why it was necessary and how StartSCH utilizes it to improve the developer experience, monitoring and reliability.

=== Metrics, Logs and Traces: OpenTelemetry

Initially the production environment just logged everything to the console. This caused logs to be lost any time the server's pod was recreated.

OpenTelemetry is a project aiming to standardize telemetry and is quickly turning into the industry standard @opentelemetry. In recent years ASP.NET Core received significant investments into its support for OpenTelemetry @aspnet-otel.

I decided to set up OpenTelemetry in our cluster. Configuring StartSCH to use it is trivial:

```cs
builder.Services
    .AddOpenTelemetry()
    .UseOtlpExporter()
    .ConfigureResource(resource => resource.AddService("startsch"))
    .WithLogging()
    .WithTracing(tracing => tracing
        .AddAspNetCoreInstrumentation()
        .AddHttpClientInstrumentation()
    )
    .WithMetrics(metrics => metrics
        .AddAspNetCoreInstrumentation()
        .AddHttpClientInstrumentation()
        .AddRuntimeInstrumentation()
        .AddMeter("*")
    );
```

This setup instruments the whole app, including logs, metrics and traces. At run-time, the only configuration it needs is an `OTEL_EXPORTER_OTLP_ENDPOINT` environment variable containing the URL of an OpenTelemetry Collector instance.

OpenTelemetry requires a number of services to be running in our cluster. These services are responsible for storing the telemetry data and making it available for human consumption. I wanted a comprehensive setup, that can be reused by our other apps.

There are all-in-one solutions for telemetry, for example SigNoz @signoz, but those didn't appear to be as widely used across the industry, as opposed to solutions comprised of multiple projects. The most commonly used tools I found for implementing an OpenTelemetry-compatible stack were the OpenTelemetry Collector, Prometheus, Loki, and Grafana. These cover, in order: relaying this data to the storage backends, storing metrics, storing logs, and letting the user conveniently access the data. For storing traces, Jaeger @jaeger seemed like the most commonly used project, but I decided on using the trace storage backend developed by the makers of Grafana, Tempo, as it was easier to set up @grafana-tempo.

While Kubernetes was designed to accommodate micro-services like these, it doesn't provide a way to reliably manage them out of the box. For this I decided on setting up a GitOps solution using Argo CD. Argo CD requires storing all Kubernetes configuration in a Git repository, and enforces that rule by overwriting manual modifications to Kubernetes resources managed by Argo CD.

== Nix package manager

The Nix package manager @nixos is an advanced Linux package manager allowing absolute control over which packages are installed. I used its `nix-shell` @nix-shell feature to create temporary shells with only certain .NET SDK versions available when validating issues with setting up the .NET SDK in @section-sdk.

= Specification <section-specification>

This chapter summarizes the functional and non-functional requirements that StartSCH is supposed to fulfill.

== Functional Requirements

StartSCH aggregates university and dormitory news and events into a single web application and lets students customize how they follow them. It distinguishes between three main user roles:

- *Guest:* Can browse the public content of the app: posts and events, organized under groups/organizations and categories.
- *Authenticated user:* Logs in using their AuthSCH account and can subscribe to receive email and push notifications.
- *Group/organization administrator:* Authenticated users who hold a privileged role in PéK for a given group can create, edit, and delete posts and events for that organization.

The application provides the following core functionality:

- Synchronizes content from a number of external websites (for example: vik.bme.hu, etk.bme.hu, vik.hk, CMSch instances, schpincer.sch.bme.hu, body.sch.bme.hu) into its database.
- Browsing and filtering: Presents posts and events in a unified feed and an explore view organized by pages and categories, supporting infinite scrolling.
- Customizable notifications: Lets users subscribe to specific organizations or categories and sends notifications about new posts through email or browser-based notifications.
- Administration: Provides admin pages with a Markdown editor and live preview so student organizations can publish their own posts and events directly on StartSCH.

== Non-Functional Requirements

- Performance: Public pages must load quickly and remain responsive even on low-end mobile devices or unreliable connections and should allow instant back/forward navigation.
- Security: Untrusted HTML and Markdown content must be sanitized against XSS, authorization should be based on PéK titles, and sensitive personal data must not be stored unencrypted on disk.
- Developer experience: New contributors must be able to run a local instance with minimal setup, without configuring an external database, OIDC credentials, or notification services.

= Architecture <section-architecture>

In this chapter I will give an overview of the architecture of StartSCH, including the services it communicates with and its data model.

== System Architecture

StartSCH is built as a monolithic ASP.NET Core web app, communicating with a number of external services:

#figure(
    mermaid("
    flowchart TB
        User[User's Browser]
        Sources@{ shape: cloud, label: \"Source Websites<br/><i>vik.bme.hu, vik.hk,<br/>etk.bme.hu, ...</i>\" }
        PeK[PéK<br/><i>pek.sch.bme.hu</i>]
        AuthSCH[AuthSCH<br/><i>auth.sch.bme.hu</i>]

        subgraph K8s[Kubernetes Cluster]
            StartSCH[StartSCH<br/><i>start.sch.bme.hu</i>]
            DB[(PostgreSQL Database)]
            OtelCol[OpenTelemetry<br/>Collector]
            OtelBack@{ shape: procs, label: \"OpenTelemetry<br/>Storage Backends\" }

            StartSCH <--> DB
            StartSCH -.->|Logs, traces, metrics| OtelCol
            OtelCol -.->|Logs, traces, metrics| OtelBack
        end

        KirMail[Kir-Mail<br/><i>mail.kir-dev.hu</i>]
        Push@{ shape: cloud, label: \"Push Notification Services:<br/><i>Google FCM,<br/>Apple APNs,<br/>Mozilla Autopush, ...</i>\" }

        User <--> StartSCH
        Sources <--> StartSCH
        PeK <-->|User Data| AuthSCH
        AuthSCH <-->|User Data| StartSCH
        StartSCH -->|Emails| KirMail
        StartSCH -->|Push Notifications| Push
    "),
    caption: [
        An overview of the architecture of StartSCH, showing the services it interacts with.
    ]
)

- Database: StartSCH persists its data using a PostgreSQL database
- PéK: Profile and Groups system, contains user roles used by StartSCH for authorization
- AuthSCH: OpenID connect identity provider used for user authentication. Syncs user data from PéK and returns it on successful sign-in.
- Source Websites: StartSCH syncs its data from these
- Kir-Mail: email provider with a JSON-based HTTP API
- OpenTelemetry: StartSCH sends its logs, traces, and metrics to an OpenTelemetry Collector, which in turn relays it to an appropriate storage backend
- Push Notification Services: provided by browser vendors, used to send Web Push notifications
- Kubernetes Cluster: services hosted in the same Kubernetes cluster

== Data Model <section-model>

This section contains an overview of the model used by StartSCH to represent its data, starting with the core model.

The following diagram shows the tables, their columns, and relationships in the database:

#figure(
  image("assets/db.svg"),
  caption: [Overview of the database schema of StartSCH, showing tables, columns, and relationships.],
)

=== Core Model

The core model is capable of representing data needed by most use cases I aim to support with StartSCH. It is built up using the following types, with the rest of the data being built around them:

#figure(
    mermaid("
    %%{init: {'class': {'hideEmptyMembersBox': true}, 'themeVariables': {'fontFamily': 'Roboto', 'fontSize': '13px'}}}%%
    classDiagram
        direction LR
        class Page
        class Category
        class Event
        class Post
        class Interest

        Page o--> Category
        Category o--> Event
        Category o--> Post
        Category o--> Category
        Event o--> Event
        Event o--> Post
        Interest --> Event
        Interest --> Category
    ", height: 3.5cm),
    caption: [
        The core types of StartSCH.
    ]
)

The rules of this model:

- Events represent real-life events. Posts represent a piece of news. Pages represent organizations publishing content.
- Events can contain other Events. Example: the Schönherz Cup could be a top-level Event, its themed days could be second-level Events, and everything else becomes a third-level Event. This way, Users only interested in a single day of the cup can subscribe to just the Event containing the sub-Events for that day.
- Posts can either be stand-alone or be attached to an Event. When attached to an Event, a Post represents updates regarding that Event.
- Events and Posts (together referred to as _Articles_) are owned by Pages. Pages can organize Articles into Categories. All Categories have a single Page they belong to.
- Collaborations between Pages can be represented by assigning Categories from different Pages to a single Article.
- As Pages do not directly contain Articles, all Pages must contain an unnamed Category representing the Page itself. This Category must be assigned to Articles that do not belong to any Category.

== Interests

`Interest` is a general type for anything a user might be interested in. For example a user might want to receive push notifications about Posts published under a certain Category: this is represented by the User subscribing to the corresponding PushWhenPostPublishedInCategory Interest.

#figure(
    mermaid("
    %%{init: {'class': {'hideEmptyMembersBox': true}, 'themeVariables': {'fontFamily': 'Roboto', 'fontSize': '13px'}}}%%
    classDiagram
        direction LR
        class Interest {
            <<abstract>>
        }
        User --> Interest : subscribes to
        class EventInterest {
            <<abstract>>
        }
        EventInterest --|> Interest
        EventInterest --> Event
        class CategoryInterest {
            <<abstract>>
        }
        CategoryInterest --|> Interest
        CategoryInterest --> Category
        ShowEventsInCategory --|> CategoryInterest
        ShowPostsInCategory --|> CategoryInterest
        EmailWhenOrderingStartedInCategory --|> CategoryInterest
        EmailWhenPostPublishedInCategory --|> CategoryInterest
        PushWhenOrderingStartedInCategory --|> CategoryInterest
        PushWhenPostPublishedInCategory --|> CategoryInterest
        ShowPostsForEvent --|> EventInterest
        EmailWhenPostPublishedForEvent --|> EventInterest
        PushWhenPostPublishedForEvent --|> EventInterest
    ", height: 12cm),
    caption: [
        Interest types and the other classes they interact with.
    ],
)

= Backend <section-backend>

This chapter describes StartSCH's backend architecture, focusing on its modular synchronization framework and custom database-backed background task queue.

== Modules

Modules are responsible for syncing data from external sites, by making HTTP requests, then updating the database.

Modules are designed to be decoupled from the rest of the app, allowing any unneeded modules to be disabled, decreasing server startup times significantly in development environments. Configuring enabled modules is done through ASP.NET Core's configuration system.

All modules must implement the following interface. The only required member is the `Id` property, which is usually implemented by the modules using C\#'s `nameof` operator. For the other two members, `IModule` defines a default no-op implementation so that modules that don't rely on those members' functionality do not have to implement them.

```cs
public interface IModule
{
    static virtual string Id => throw new NotImplementedException();
    static virtual void Register(IServiceCollection services) { }
    void RegisterPollJobs(PollJobService pollJobService) { }
}
```

Modules are registered into the ASP.NET dependency injection container using a custom ```cs WebApplicationBuilder.AddModule<TModule>()``` extension method. This call invokes the `Register` static virtual method, letting the module register its own services, like synchronization jobs or initializers.

The `AddModule` function also determines whether a given module is enabled by reading the app's configuration and returns without registering if the module is disabled.

=== Synchronization Jobs

Synchronization jobs (called poll jobs in the code) contain the actual logic for the syncing done by modules. They are registered by modules in their `RegisterPollJobs` methods. The below sample code registers a synchronization job defined in the `VikBmeHuPollJob` class to run every 2 hours:

```cs
public void RegisterPollJobs(PollJobService pollJobService)
{
    pollJobService
        .Register<VikBmeHuPollJob>()
        .SetInterval(TimeSpan.FromHours(2));
}
```

Synchronization jobs implement the `IPollJobExecutor` interface containing a single ```cs Task Execute(CancellationToken cancellationToken)``` method. The `PollJobService` then runs these in the background, requesting a synchronization job instance from the ASP.NET dependency injection container, then calling the `Execute` method. If the job fails, the PollJobService retries it a few more times, using exponential backoff so as to guarantee not overloading the other server.

=== Implementing a Synchronization Job

A synchronization job is free to decide on how to accomplish the synchronization. Certain implementations can use simple JSON APIs, while others parse RSS feeds or scrape plain HTML. The only common feature between them is that they have access to a single EF Core `DbContext` instance and must update the database using it without corrupting unrelated data. In the next section I will briefly walk through how synchronization is done by the CMSch module.

==== CMSch Synchronization

CMSch is a project developed by Kir-Dev, a web development group at our dormitory, for providing the website of the numerous events organized there. CMSch is a Spring Boot app with a single-page app frontend. StartSCH contains a list of the frontend URL of a number of CMSch instances. It then registers a synchronization job for each of them that runs every 30 minutes and:

1. Requests the `index.html` and extracts the backend API's address from it.
2. Reads its `/api/app` JSON endpoint containing the CMSch configuration telling us which features are enabled.
3. Decides on a title for the event based on certain sources, such as the `<title>` element of the `index.html`, or the fields in `/api/app`.
4. Creates or updates the `Page` record in the database.
5. Creates or updates a root `Event` record, choosing to create a new one after around two and a half months of inactivity on the site.
6. If enabled, requests news posts and events from it and adds new entities to the DB, updates existing ones and removes any that are no longer returned by the CMSch instance.


== Background Tasks

In the software development industry, message queues are used to decouple when a certain piece of work is requested from when it is actually executed. This can be utilized to spread processing load over multiple servers or to defer lower-priority work.

In the development of StartSCH, the need for a message queue came up when designing the backend for push notifications: a user executes an action, which in turn triggers notifications. All operations in ASP.NET usually happen in async functions, which exit once a response has been sent. Instead of sending notifications in the request processing pipeline, notifications are first persisted to the database and then a message queue thread handles the message.

Another reason a message queue is crucial is ensuring atomicity for all operations in notification sending. As sending notifications requires interacting with external services, if all operations ran in the same context, a single failing notification would leave notifications in an inconsistent state: we can either retry all notifications and risk sending duplicates or stop the operation altogether and risk certain users not receiving the notification. I solved this by breaking up notifications into smaller, nearly atomic operations, which get stored in the database and can be retried if they fail.

As a single user request can trigger thousands of notifications, instead of creating all atomic notifications in the request's pipeline, creating these messages is also delegated to the message queue: the request handling pipeline creates a request for notifications, which the message queue then turns into the individual notifications in a single database transaction. This speeds up responding to the user and also enables retrying the operation if it fails.

Instead of the more traditional route of relying on an external message queue like RabbitMQ, StartSCH implements its own message queue system built on its SQL database and ASP.NET hosted services. Not relying on an external service simplifies local development, as a new developer doesn't have to spend time setting up and later on doesn't have to maintain it. Additionally, a custom implementation enables certain kinds of performance optimizations, such as batching certain messages, which in turn enables relaying emails to the email service in batches.

=== Background Task Implementation

Background tasks are stored in the database in the form of an implementation of the `BackgroundTask` abstract class using Entity Framework's table-per-hierarchy mapping @efcore-tph: all background tasks are stored in the same database table, with the `Discriminator` column telling EF which concrete type a given row represents. The `BackgroundTaskManager` service then queries this table in a loop and sends the tasks to handlers.

Background task handlers are responsible for completing background tasks.

```cs
public interface IBackgroundTaskHandler<TBackgroundTask>
   where TBackgroundTask : BackgroundTask
{
    Task Handle(
        List<TBackgroundTask> batch,
        CancellationToken cancellationToken
    );
}
```

A background task and its handler is registered in `Program.cs`:

```cs
builder.Services
    .AddScopedBackgroundTaskHandler<SendEmail, SendEmailHandler>(
        maxBatchCount: 3, maxTasksPerBatch: 100, handlesDeletion: false
    );
```

Certain task types can be optimized by executing them in batches. Currently StartSCH uses Kir-Mail for sending emails, which has an endpoint that supports multiple recipients for the same message. StartSCH then looks at the currently pending batch of emails and for any messages where everything other than the recipient is identical get grouped together and sent in a single batch. The above sample code configures email sending for this: `maxBatchCount` sets how many batches can be in-flight at a time, `maxTasksPerBatch` specifies the maximum number of tasks in a single batch.

Once a batch of tasks is completed, `BackgroundTaskManager` removes them from the database. As certain handlers update the StartSCH database, their DB row should ideally be removed as part of an atomic transaction. This is supported by setting the `handlesDeletion` parameter to `true`, after which the manager will not try to delete the DB row again, and instead assumes the handler has already deleted it.

= Frontend <section-frontend>

StartSCH takes advantage of the versatility of Blazor by utilizing all of its different render modes: static server-side rendering for the pages receiving the most traffic, interactive server-side rendering for admin pages requiring frequent communication with the database, and interactive client-side rendering for the calendar editor requiring resource-efficient but capable interactivity. This chapter will showcase how StartSCH uses Blazor and how Blazor can be combined with Lit web components to work around its limitations.

== Static Server-Side Rendering on Public Pages

Commonly used pages, reachable without logging in, such as the home page, event or post pages, or the explore page use Blazor's static server-side rendering (static SSR) mode. This enables them to work as classic, multi-page application (MPA) pages, where the server only sends HTML to the client and all interactions happen through HTML's built-in functions, such as navigation by clicking `<a>` links, submitting `<form>`s, or through simple JavaScript code. As certain interactions still require a significant amount of logic, we complement this mode with lightweight web components built using the Lit library.

In this section I will explain how I managed to speed up back and forward navigation using the bfcache of browsers and how StartSCH uses client-side JavaScript with Lit components and HTMX to make static pages interactive.

=== Enabling Instant Navigation Using the Bfcache

While Blazor initially only supported single-page mode with either Blazor Server (now called interactive server-side rendering) or Blazor WebAssembly (now called interactive WebAssembly rendering), it has recently gained support for creating multi-page apps (MPA) using static SSR. The reason I prefer MPAs is that instead of back and forward navigation being overridden and simulated by JS code, MPAs let the browser handle it. When using built-in navigation and clicking a link, the browser takes a snapshot of the current page and opens the target link in a new context. This allows it to restore that snapshot when the user presses the back button, making back navigation (and forward navigation in a similar fashion) instant.

By default, Blazor's static SSR still relies on a SPA-like navigation, where, for internal links, instead of letting the browser do the navigation, Blazor intercepts it, requests the target page using `fetch`, then patches the current page @blazor-navigation. Once I disabled this feature (called enhanced navigation) by applying `data-enhance-nav="false"` onto the `<body>` element in my root component, I noticed that back/forward navigations were slow. After researching why it could be, I found that the feature that makes back/forward navigations instant is called "bfcache" or "back/forward cache" @mdn-bfcache @webdev-bfcache. The bfcache has a certain number of requirements to trigger, one of them being that the page's `Cache-Control` header must not contain `no-store`.

ASP.NET returns `no-store` for every Blazor page, which explains why it wasn't using the bfcache. This was also confirmed by the bfcache debug page in Chrome DevTools:

#figure(
    image("assets/chrome_bfcache_page.png"),
    caption: [
        An image of the Back/forward cache page in Chrome's DevTools showing the page being ineligible for the bfcache. As Chrome has recently started allowing caching of `no-store` pages @chrome-bfcache-ccns, I had to use the `--disable-features=CacheControlNoStoreEnterBackForwardCache` flag to reproduce the issue.
    ]
)

Once I had that, I went on to investigate why ASP.NET was setting that header. Unfortunately, it is not a well documented feature, but as ASP.NET is open source, I just cloned its repository from GitHub and looked through its code.

Searching for `no-store` and skipping unit tests led me to `DefaultAntiforgery.SetDoNotCacheHeaders` @aspnetcore-default-antiforgery which does the exact thing I was looking for: sets `Cache-Control` to `no-store`. `SetDoNotCacheHeaders` is then called by `DefaultAntiforgery.GetAndStoreTokens` @aspnetcore-default-antiforgery, which in turn is called by a `Response.OnStarting` hook registered by Blazor's `RazorComponentEndpointInvoker` @aspnetcore-razor-invoker. This means that anytime ASP.NET serves a Blazor page, the `no-store` header is set.

The `GetAndStoreTokens` method was originally supposed to be used on pages with forms to acquire antiforgery tokens which are used to validate form requests against cross-site request forgery (XSRF) attacks, and at the same time mark the page as uncacheable. But as ASP.NET can't know before starting the HTTP response whether a given Blazor page will contain a form, it requests the antiforgery tokens every time and in turn marks any Blazor page as uncacheable. An issue documenting this is open in the ASP.NET Core GitHub repository @aspnetcore-issue-54464.

I worked around this using a simple ASP.NET middleware, that registers for the same hook, but will run after Blazor's, and can therefore override the value set by Blazor:

```cs
app.Use((context, next) =>
{
    context.Response.OnStarting(() =>
    {
        if (context.Response.Headers.TryGetValue(HeaderNames.CacheControl, out var cacheControlHeader)
            && cacheControlHeader == "no-cache, no-store")
            context.Response.Headers.CacheControl = "no-cache";
        return Task.CompletedTask;
    });
    return next();
});
```

This decreases security slightly as all browsers will now be able to cache pages with sensitive content, but as the cache timeout is usually low for bfcache, (only 10 minutes in Chromium @chromium-bfcache), it was a worthwhile tradeoff for user experience.

=== Client-Side Interactivity on Static Pages

Web Components are a standardized feature of web browsers @mdn-web-components allowing developers to define custom elements using JavaScript that act as though they were built-in HTML elements. These components can be interacted with using the classic HTML interfaces: data can be passed to them by setting attributes on them and they can provide updates using standard HTML events, making them perfect as a complement to Blazor. To be able to define these elements easier, I chose to rely on the Lit library created by Google. Lit allows defining web components in a declarative style, making them less error-prone and easier to maintain.

For sharing state across unrelated Lit components, I decided to use JavaScript signals, a reactive state pattern that gained significant traction in recent years. A result of this popularity was a proposal to standardize signals, which created the `signal-polyfill`. As Lit has experimental compatibility using the `@lit-labs/signals` package with `signal-polyfill`, I decided to use it.

Using signals allowed me to define complex relations in a declarative way. An example is the "interest index" used by interest subscription buttons to decide their state: the only manually updated data structure is the `subscriptions` `SignalSet<number>`, containing the IDs of the Interests the user is subscribed to. When a user presses a button to subscribe to an Interest, the Interest's ID is added to this collection and all dependent views, such as those of parent or children Interests, update automatically.

=== Material Design Components using the Material Web library

I also added Google's Material Web library, containing web component implementations of basic Material Design components, and also built with Lit. Material Web provides the basis for most button elements used on StartSCH, and a few other components are also used from it, such as icons, icon buttons, chips, text fields, and dialogs.

Certain Material Web components had issues with interacting with Blazor, to fix this I created wrapper Blazor components for them. Examples of such components are text fields which weren't reflecting their values to the Blazor side after a user input or dialogs which required calling JavaScript methods to open or close instead of being declarative. These wrapper components are defined in the `StartSch.Wasm` project and have an `Md` prefix.

=== Infinite-Scrolling using HTMX

For pages containing a list of items, instead of using paging, StartSCH relies on infinite scrolling, where as soon as the user reaches the bottom of the items, new items are loaded, making the page seem as if it was infinite. To accomplish this, I used the HTMX library. When rendering a page containing an infinite list, StartSCH injects invisible `<div>` elements containing HTMX attributes: a sentinel element in the middle of each page and an insertion point after each page.

```html
<!-- First half the page -->

<!-- Sentinel -->
<div hx-get="@NextLink"
     hx-trigger="intersect once"
     hx-target="#@_insertionPointId"
     hx-swap="outerHTML"></div>

<!-- Second half of the page -->

<!-- Insertion point -->
<div id="@_insertionPointId"></div>
```

When a sentinel element comes into the user's viewport (`hx-trigger="intersect once"`), it triggers a `GET` request to the URL specified using `@NextLink` and replaces (`hx-swap="outerHTML"`) the element with the ID from the `@_insertionPointId` variable. By having the sentinel in the middle of a page, we can pre-fetch the next page before the user reaches the end of the current page.

`@NextLink` is specified by the Blazor page containing the infinite list, usually pointing at the same path with an `after` query parameter appended. The `after` parameter contains a cursor, which identifies the last element of the rendered infinite list page. By requesting the next page based on a cursor, we implement cursor pagination, which is superior to offset pagination (where instead of a cursor, a page index is specified) in two ways:
- it's resilient to the list being modified, by always loading a page starting right after the last item, and therefore reducing the chances of items being skipped or showing up twice,
- and it improves the performance of the database query serving a page request by letting the database use indexes.

To let Blazor pages contain all of the logic needed to render a given infinite list, I had to come up with a way to let them render both the original HTML document and also just the HTML of the infinite list pages. To accomplish this, I moved the HTML shell (the `<html>`, `<head>` and `<body>` definitions) included in `App.razor` by the original Blazor template to a standalone Blazor layout called `DocumentLayout`. This way, each Blazor page can decide itself whether to render the shell, allowing pages containing HTMX infinite lists to skip rendering the shell when serving an HTMX request by choosing not to render a ```html <LayoutView Layout="@typeof(DocumentLayout)">```, if the `after` HTTP query parameter is set, which is used as the indicator for an HTMX request.

== Interactive Server-Side Rendering on Admin Pages

Admin pages, such as the ones used to edit posts and events, contain a significant amount of interactivity and business logic, are used infrequently, but need to load fast. These conditions are perfect for Blazor's interactive server-side rendering mode, where, after loading the initial HTML page, the browser connects to the server through a WebSocket and, using the SignalR protocol, sends all user interactions to the server which contains a copy of the DOM of the user's browser, computes any updates caused by the interaction, then returns a diff to the user which will then get applied by JavaScript.

Using server-rendering on these pages allowed me to write less code without compromising on the user's experience.

#figure(
  image("assets/post_editor.png"),
  caption: [
    The post editor page showing a live preview of the post.
  ],
)

== Interactive WebAssembly Rendering in the Calendar Editor

The personal calendar editor page, built as my project laboratory, uses Blazor's interactive WebAssembly rendering mode, where all interactions are processed in the user's browser using C\# code running in WebAssembly. While a significant amount of data can be passed to the client through pre-rendering, this mode requires using HTTP APIs to communicate with the server, implemented using ASP.NET Core controller-based web APIs.

This mode allowed me to share the code of the calendar transformations and other components with the server, while also not having to rely on server-side rendering, as that can be slow for mobile use.

== Email Templating using Blazor

As Blazor components can be rendered outside of ASP.NET @blazor-render-outside, StartSCH uses it for templating emails, for example rendering the verification email is as simple as the following:

```cs
EmailVerificationData data = new(userId, emailAddress);
return await BlazorTemplateRenderer.Render<EmailVerificationEmailTemplate>(new()
{
    { nameof(EmailVerificationEmailTemplate.EmailVerificationData), data }
});
```

The `BlazorTemplateRenderer` service's `Render` method then just creates a dependency injection scope, creates an instance of Blazor's built-in `HtmlRenderer`, then renders the given component with the given parameters into an HTML string:

```cs
public async Task<string> Render<TComponent>(Dictionary<string, object?> parameters)
    where TComponent : IComponent
{
    await using var scope = serviceProvider.CreateAsyncScope();
    await using var htmlRenderer = new HtmlRenderer(scope.ServiceProvider, loggerFactory);
    return await htmlRenderer.Dispatcher.InvokeAsync(async () =>
    {
        var parameterView = ParameterView.FromDictionary(parameters);
        var root = await htmlRenderer.RenderComponentAsync<TComponent>(parameterView);
        return root.ToHtmlString();
    });
}
```

== Optimizing Asset Loading using Fingerprinting

As StartSCH uses multi-page navigation, it's important to ensure that each page load only uses the minimum amount of traffic. To accomplish this, StartSCH uses a technique called fingerprinting, where all JavaScript and CSS links contain a hash of their contents. This way they can be marked as `immutable` using the `Cache-Control` HTTP header and the browser will cache them forever (or until they get evicted due to automatic cache optimization in browsers), making the page eligible to render as soon as the initial HTML request has returned and has been parsed.

Fingerprinting is a built-in feature of Blazor: when using the ```html <link rel="stylesheet" href="@Assets["css/app.css"]"/>``` syntax, Blazor will render a fingerprinted link.

StartSCH relies on the Google Fonts service for loading fonts, but this means that font links can't be fingerprinted in a built-in way.

Loading fonts from Google Fonts is done by adding a stylesheet link to the HTML document. When a user's browser requests that stylesheet, the Google Fonts API returns CSS code with links to the actual font files. As these font file links are marked with a high cache time (usually one year), I decided to cache the CSS results on the server and inline them in the HTML page, saving the browser from a round-trip each time a page loads.

= Security and Reliability <section-security-and-reliability>

This chapter covers the measures taken to keep StartSCH secure and reliable, including HTML sanitization, centralized authorization, OpenID Connect authentication, IPv6 connection handling, and encrypted calendar caching.

== Cross-Site Scripting (XSS) Mitigation and Markdown to HTML Conversion

Quite a few entities on StartSCH contain HTML content: posts have an excerpt and content, events have a description. These pieces of information may come from external websites through syncing done by modules or may be written by the users of StartSCH in the editor pages. Neither of these two sources are validated by a human before being shown on StartSCH, which exposes StartSCH users to cross-site scripting attacks, where a malicious actor can run their own code in the user's browser by injecting malicious HTML code into these sources. To counteract this, StartSCH runs external HTML content through comprehensive HTML sanitization using open-source libraries, before showing it to the user.

HTML sanitization is handled by the `TextContent` C\# class, which is also the only way to convert Markdown-coded strings to HTML and also the only way to modify the formatting of HTML content. Merging these responsibilities into a single class ensures that displaying Markdown or HTML without proper sanitization is not possible.

== Authorization

The first implementation of authorization in StartSCH relied on ASP.NET's resource-based authorization @aspnet-resource-auth, but as authorization rules in StartSCH evolved, implementing the access control rules outlined in @section-model became fragile with a lot of repetition scattered across the codebase and it quickly became obvious that solely relying on the authorization functionality of ASP.NET wouldn't scale for this app.

In my opinion, the biggest issue with ASP.NET's built-in authorization was that it was designed for HTTP REST API-based usage, where a single request either reads or modifies a single resource. When an API controller method wants to check authorization, it invokes ```cs IAuthorizationService.AuthorizeAsync(ClaimsPrincipal user, object resource, IAuthorizationRequirement requirement)``` with the currently authenticated user (represented as a `ClaimsPrincipal` using its claims), a resource the user is trying to access, and a requirement representing the operation to authorize. All registered `IAuthorizationHandler`s are then invoked and if any of them succeed the authorization request succeeds. When trying to use this on a Blazor page to decide whether edit buttons should be shown on a post, this turned into $"numberOfAuthorizationHandlers" * "numberOfPostsOnPage"$ operations, made worse by certain handlers making database requests. While caching could be used to work around some database requests, it can't alleviate all of them.

To solve this I moved all authorization logic into a central `AuthorizationService` class:

```cs
public class AuthorizationService(IHttpContextAccessor httpContextAccessor)
{
    public FrozenSet<int> AdministeredPageIds => field ??=
        httpContextAccessor.HttpContext!.User.Claims
            .Where(c => c.Type == Constants.StartSchPageAdminClaim)
            .Select(c => int.Parse(c.Value))
            .ToFrozenSet();

    private bool CanAdminister(Category category)
    {
        return AdministeredPageIds.Contains(category.PageId);
    }

    private bool CanAdministerAnyCategories(IEventNode node)
    {
        return node.Categories.Any(CanAdminister);
    }

    ...
}
```

This allows us to verify all access control logic in a single place and opens up significant efficiency optimizations not possible with ASP.NET's authorization. 

An example of the new possibilities is the ability to define access control rules as Entity Framework queries. This allows us to push authorization to the database level, which lets the database skip returning rows we know can't show up in response, while also keeping all logic in C\# and in a single file. The following example method takes a reference to the `Posts` database table and the current time, then applies a filter to only return rows the user is authorized to see.

```cs
public IQueryable<Post> WhereUserCanRead(
    IQueryable<Post> posts, Instant currentInstant)
{
    return posts.Where(p =>
        p.Published < currentInstant
        || p.Categories.Any(c => AdministeredPageIds.Contains(c.PageId))
    );
}
```

The above EF filter gets seamlessly inlined into another query, producing the following SQL:

```sql
SELECT p."Id", p."ContentMarkdown", p."Created", p."EventId",
       p."ExcerptMarkdown", p."ExternalIdInt", p."ExternalUrl",
       p."Published", p."Title", p."Updated"
FROM "Posts" AS p
WHERE p."Published" < @currentInstant OR EXISTS (
    SELECT 1
    FROM "PostCategory" AS p0
    INNER JOIN "Categories" AS c ON p0."CategoryId" = c."Id"
    WHERE p."Id" = p0."PostId" AND c."PageId" = ANY (@administeredPageIds))
```

== OpenID Connect Authentication

For authentication, StartSCH relies on an OpenID Connect (OIDC) Identity Provider (IdP) called AuthSCH that is developed by and for the students of the Schönherz Dormitory. This allows the users to log in using the same account they use at numerous different sites developed at the dormitory. As AuthSCH supports EduID login, StartSCH users can also log in using EduID, by selecting it at the AuthSCH login screen.

As it's a goal of StartSCH to minimize the time spent on configuration of any external services in a development environment, I decided to rely on the data returned by AuthSCH on a successful sign-in to populate the Pages database table and to grant user authorization.

AuthSCH exposes a user info endpoint standardized as part of OIDC with a response similar to the following:

```json
{
    "name": "Mekk Elek",
    ...
    "email": "elek.mekk@example.com",
    "email_verified": false,
    ...
    "pek.sch.bme.hu:activeMemberships/v1": [
        {
            "id": 123,
            "name": "Simonyi Károly Szakkollégium",
            "title": [ "tag" ]
        },
        {
            "id": 321,
            "name": "KIR fejlesztők és üzemeltetők",
            "title": [ "körvezető" ]
        }
    ],
    ...
    "meta.pek.sch.bme.hu:updated_at": -859302370,
    ...
    "sub": "6b329055-00f6-4ead-9904-963c4435a3d8",
    "updated_at": -859302370
}
```

ASP.NET then calls that endpoint automatically at the end of a sign-in. My only job to get data out of it was to register a handler for the `OnUserInformationReceived` hook exposed by ASP.NET's OIDC integration:

```cs
builder.Services.AddOptions<OpenIdConnectOptions>(/*...*/)
    .PostConfigure(((OpenIdConnectOptions options, IServiceProvider serviceProvider) =>
    {
        options.Events.OnUserInformationReceived = async context =>
        {
            await using var scope = serviceProvider.CreateAsyncScope();
            await scope.ServiceProvider
                .GetRequiredService<UserInfoService>()
                .OnUserInformationReceived(context);
        };
    }));
```

`UserInfoService` then creates or updates the `User` record in the database, and then as the user info endpoint returns `Page` data from PéK, it also creates or updates those `Pages`. Once these complete, the user receives admin access to any pages where, based on AuthSCH, they have a privileged title.

== Handling IPv6 Issues with a Custom Happy Eyeballs Implementation

While working on a module for syncing content from the website of VIK HK (the Student Council of the Faculty of Electrical Engineering and Informatics), `vik.hk`, I ran into an issue where certain requests sometimes took about a minute to return. After some investigation, I noticed that while `vik.hk` had DNS AAAA records, it wasn't actually listening for traffic on that address. This turned out to be a common issue with IPv4/IPv6 dual-stack services and is handled by browsers using a protocol called Happy Eyeballs defined in RFC 6555 @rfc6555 and RFC 8305 @rfc8305. While Happy Eyeballs is supposed to make loading sites faster by sending requests across both IPv4 and IPv6 transports in parallel and keeping whichever connection returns faster, but as a side effect, also handles issues like this.

Unfortunately, ASP.NET Core does not implement the Happy Eyeballs protocol @slugcat-happy-eyeballs @dotnet-runtime-26177 @dotnet-runtime-87932 @dotnet-runtime-117548.

After searching around for C\# implementations of Happy Eyeballs, none of them were comprehensive enough for my liking, so I decided to create my own based on them that aims to be closer to the one specified in the latter RFC.

My Happy Eyeballs implementation is based on RFC 8305 @rfc8305, implementing it as closely as possible: it includes parallel DNS queries, gives IPv6 a 50 ms resolution delay if IPv4 returns first, then tries each DNS response, alternating between IPv6 and IPv4, then returns whichever connects first, disposing of the unsuccessful connections.

#figure(
    mermaid("
    sequenceDiagram
        participant C as StartSCH
        participant DNS as DNS Resolver
        participant V6 as IPv6 Host (Unreachable)
        participant V4 as IPv4 Host

        par
            C->>DNS: AAAA query
            C->>DNS: A query
        end
        DNS-->>C: A response
        Note right of C: Wait up to 50 ms
        DNS-->>C: AAAA response

        C->>V6: TCP connect
        Note right of C: No response after 250 ms
        C->>V4: TCP connect
        V4-->>C: Connected
        C--xV6: Dispose unfinished IPv6 socket
        Note right of C: Return IPv4 NetworkStream
    "),
    caption: [
        A sequence diagram demonstrating how StartSCH handles an IPv6 address being advertised in DNS but not actually being reachable.
    ],
)

== Encrypting Users' Sensitive Calendar Data

StartSCH aims to store as little personally identifiable information (PII) as possible, but the personal calendar editor feature requires working with the calendars of users, which if leaked could reveal a user's schedule. To guarantee that this does not happen, no plain calendar data is ever stored on disk by StartSCH: it's either only kept in memory or stored encrypted on the disk. This is made possible by storing the encryption key in the URL Google Calendar polls.

=== Encrypted On-Disk Caching for iCalendar Data

After using the calendar editor for a while, I noticed that Neptun events occasionally don't show up in my Google Calendar. The root cause of this was revealed to be that the Neptun instance of BME goes offline between 4:00 and 6:00 in the morning every day @bme-etk. StartSCH originally handled this by returning an empty calendar for it, which in turn resulted in Google Calendar clearing all events for that calendar. Neptun downtimes weren't an issue for Google Calendar, as without StartSCH as a proxy, it just retries the request later, without touching the events in the user's calendar.

Solving this requires persisting events in StartSCH, so that when a source returns an error, StartSCH can return cached events to Google Calendar. A number of issues came up when I tried to solve this:
- If we persist events in RAM, a server restart clears the cache and any requests run into the original issue.
- To solve a restart clearing the cache, we could persist it on disk, but that requires encryption at rest currently only possible with the user's own encryption key.
- To not waste the resources of the calendar source services (Neptun and Moodle), we need to deduplicate identical requests across users.

The solution I came up with is the following: derive the encryption key from the request URL and use it to encrypt calendar contents before storing it on disk. This way the only way to recover a calendar's contents given access to the StartSCH database is to know its URL. As knowing the URL already provides access to the calendar, this was a sensible compromise.

After each `.ics` request:
1. Take the URL and the resulting iCalendar data.
2. Derive two keys from the URL using a SHA256-based key-derivation function using different purposes: one key stored in the database and used as the lookup key for the cache, and another one used to encrypt the iCalendar data.
3. Compress the iCalendar data using deflate.
4. Encrypt the compressed iCalendar data using AES-GCM.
5. Store the lookup key (`UrlHash`) and the encrypted data (`Data`, `Nonce`, and `Tag`) in the database in the following table:

```cs
public class CachedIcsResponse
{
    public int Id { get; set; }
    public byte[] UrlHash { get; set; } = null!;
    public Instant UpdatedAt { get; set; }
    public byte[] Data { get; set; } = null!;
    public byte[] Nonce { get; set; } = null!;
    public byte[] Tag { get; set; } = null!;
}
```

All crypto logic for the on-disk calendar cache is implemented in the `CachedIcsCrypto` class:

```cs
public static class CachedIcsCrypto
{
    public static byte[] DeriveLookupHash(string url) {...}
    public static (byte[] data, byte[] nonce, byte[] tag) Encrypt(
        string url, string ics
    ) {...}
    public static string Decrypt(
        string url, byte[] data, byte[] nonce, byte[] tag
    ) {...}
    ...
}
```

`DeriveLookupHash` turns an `.ics` URL into a hash that is used as the key in the database, `Encrypt` compresses and encrypts iCalendar data, `Decrypt` decrypts and decompresses.

= Developer Experience <section-dx>

After contributing to numerous other projects made by students, the most important issue I experienced is that setting up a developer environment with an IDE, running, and debugging the app sometimes takes more time than the actual, sometimes one-line change a contribution entails. Learning from this, StartSCH is designed to be as easy to get running on a new contributor's computer as possible. In this chapter I will showcase how it's possible to get a local version of StartSCH running by just installing a .NET SDK and a JavaScript package manager, then executing `dotnet run`.

== Setting up the SDK <section-sdk>

The most common issue I personally ran into when contributing to other projects is setting up the correct JDK (Java Development Kit) version, as installing multiple versions is not supported without pulling in other dependencies. As StartSCH is built on .NET, it requires setting up the .NET SDK (Software Development Kit), which contains all the necessary software needed to build and run a .NET app. Luckily .NET supports multiple SDK installations out of the box, while providing ample tooling to make working with them easy.

The `global.json` file is used to specify the .NET SDK version needed to run the app. As of writing it looks like this for StartSCH:

```json
{
    "sdk": {
        "version": "10.0.300",
        "rollForward": "latestMinor",
        "allowPrerelease": false
    }
}
```

The above tells the `dotnet` command line interface (CLI) which SDKs a user should have to build StartSCH: at least 10.0.300, including newer minor versions, but disallowing major version upgrades or pre-release, possibly unstable versions. If a contributor has the wrong SDK installed, running a `dotnet` CLI command explains the issue and guides them to documentation with additional help. This behavior can be easily tested using a Nix shell:

```sh
# Enter a Nix shell with only the .NET 9 SDK installed
nix-shell -p dotnet-sdk_9
# Go to the directory containing the server project
cd ~/src/StartSCH/StartSch
# Try to run the server
dotnet run
```

This will produce the following error message:

```
The command could not be loaded, possibly because:
  * You intended to execute a .NET application:
      The application 'run' does not exist.
  * You intended to execute a .NET SDK command:
      A compatible .NET SDK was not found.

Requested SDK version: 10.0.300
global.json file: /home/albi/src/StartSCH/global.json

Installed SDKs:
9.0.321 [/nix/store/9mn5q0rnd8rh373ikjabvfkcfy5k2gvb-dotnet-sdk-9.0.321/share/dotnet/sdk]

Install the [10.0.300] .NET SDK or update [/home/albi/src/StartSCH/global.json] to match an installed SDK.

Learn about SDK resolution:
https://aka.ms/dotnet/sdk-not-found
```

Kir-Dev recently had an event where we tried to get some new contributors onboarded to the project and one major issue that came up was with setting up the SDK. I initially attributed that to the Linux package manager they used, but as I found out when writing this section, the actual issue was caused by having `"rollForward": "latestMajor"` in `global.json` which configures `dotnet` to use the latest SDK version installed on a developer's computer. While building an app using a newer SDK is possible, running it still requires a runtime with a matching major version. Testing this was also made easy using Nix: I installed SDK 11, `dotnet build` worked, `dotnet run` did not.

All modern versions of the `dotnet` CLI also include support for checking installed .NET versions by running `dotnet --info`.

== JavaScript and CSS tooling

To save contributors from having to remember to run it manually, Bun is integrated into the .NET build step by configuring MSBuild in `StartSch.csproj`:

```xml
<Target Name="BundleStaticAssets" BeforeTargets="ResolveProjectStaticWebAssets">
    <Exec Command="bun install" />
    <Exec Command="bun run build" Condition="'$(Configuration)' != 'Release'" />
    <Exec Command="bun run build:prod" Condition="'$(Configuration)' == 'Release'" />
    
    <ItemGroup>
        <Content Include="wwwroot\**\*.*" />
    </ItemGroup>
</Target>
```

The above installs NPM dependencies and transpiles JS and CSS code as part of the `dotnet` build step, switching between development and release configuration based on the existing .NET convention. `wwwroot` is a conventional directory in ASP.NET that stores static files served by the server. The `<Content>` build item is needed to trigger reading the `wwwroot` files again after the Bun build step, otherwise the build system won't pick up changes made by Bun, as they happen after the start of the build.

== Setting up a Database

The most common external service our apps rely on is a database, which in turn is the second biggest blocker for contributors. The biggest issue is installing the database software and configuring it to accept connections from our app and configuring our app to connect to it. To solve this, StartSCH supports SQLite as a database service in addition to PostgreSQL. This is possible partly because of Entity Framework and also because of the two systems using standard SQL.

When a new contributor first runs `dotnet run` without configuring a database connection, StartSCH will create a SQLite database and use it. Additionally migrations are applied automatically on startup, freeing up the contributor from having to worry about it.

== Development Authentication

Currently, users' access to edit content is determined based on the data returned by AuthSCH at login, which in turn receives its data from PéK (Profile and Groups), our administration system. While this works as intended in production by restricting access only to privileged users, in development contributors need to be able to try out certain functionality gated by authorization. To facilitate this, when the ASP.NET runtime environment @aspnet-environments is set to `Development`, a development authentication page is available that can be used to get access to 5 sample pages.

#figure(
    image("assets/dev_auth_page.png"),
    caption: [
        The StartSCH development authentication page, with a list of selectable test Pages, and a tip on how to configure AuthSCH, triggered by clicking the primary sign-in button without AuthSCH being configured.
    ]
)

The development authentication page also allows new contributors to forego acquiring an AuthSCH credential and can just use the development authentication instead, saving them even more time and effort.

== Email and Push Notification Configuration

While the database and identity provider credential setup took the most effort to create a fallback for, it might still be worth to note that StartSCH also works without configuring Kir-Mail or Web Push credentials:
- As Kir-Mail is just an implementation of the `IEmailService` interface, when it's not configured, a simple `NoopEmailService` is registered instead of it, which logs the number of emails it was supposed to send.
- Web Push only requires configuring VAPID (Voluntary Application Server Identification) @rfc8292 credentials which are only required by certain browsers @mdn-pushmanager and can therefore be left as empty, in which case the user's browser will just reject when attempting to subscribe to push notifications.

== Most Modules are Disabled in Development

To speed up startup in development, modules other than SCH-Pincér are disabled by default. Additionally this helps with the quick restarts common in development putting needless load on external services StartSCH interacts with. The reason Pincér is the only enabled module is that it has an explicit, optimized endpoint for synchronizing with StartSCH and it's also owned by us, so we can guarantee that frequent synchronization attempts don't cause issues. Having a module enabled can be used instead of seeding the database with test data.

= Summary and Results <section-summary-and-results>

In this project I have implemented a strong foundation for the application, with the core model, the module and background task features providing a platform for future work. The bfcache and fingerprinting work has made using the site significantly faster and more enjoyable.

While Blazor certainly has quirks and very specific syntax for edge-cases (such as `@bind`), type-safety, editor support, and not having to write DTOs (Data Transfer Objects) pays for it.

The recent Kir-Dev event for getting people involved in the project, mentioned in @section-sdk, has shown that contributing to StartSCH is absolutely possible with a pull request being merged from each participant.

StartSCH has been deployed at `start.sch.bme.hu` for the last one and a half years and has seen continuous growth over that time, as evidenced by statistics from the Google Search Console, with a clear peak around the start of the fall semester:

#figure(
  image("assets/search_console_clicks_graph.png"),
  caption: [
    Graph from Google Search Console showing the increase of clicks over time.
  ],
)

It has become a top result for searches relating to university information and dormitory events:

#figure(
  table(
    columns: (auto, auto),
    align: (left, right),
    table.header([*Top queries*], [*Clicks*]),
    [bme diplomaosztó 2026], [87],
    [startsch], [67],
    [bme gpk tanulmányi ösztöndíj 2026], [22],
    [sch qpa], [14],
    [bme pótfelvételi 2026], [13],
    [bme sportösztöndíj], [13],
    [sch], [8],
    [bme gpk tanulmányi ösztöndíj eredmények], [8],
    [bme gpk tanulmányi ösztöndíj], [7],
    [bme gpk diplomaosztó 2026], [7],
    [bme vbk diplomaosztó 2026], [7],
    [start sch], [7],
    [sch body], [6],
    [schönherz qpa], [6],
    [bme kjk zh naptár], [5],
    [bme vik ösztöndíj 2026], [5],
    [bme tanulmányi ösztöndíj], [4],
    [bme ösztöndíj összege], [4],
    [diplomaosztó bme 2026], [4],
  ),
  caption: [
    Search queries for StartSCH resulting in the most clicks from Google Search Console.
  ],
)

This data and talking with other students has shown that there is a need for StartSCH, giving me motivation to keep working on it.

== Future Work with AI Agents

With the proliferation and advancement of AI-based agents, creating and maintaining new StartSCH modules can become fully automated. For example, when recently there was an issue with etk.bme.hu updating the URL of events, causing syncing to fail, the following prompt with the StartSCH codebase selected was enough to get an agent to diagnose the issue and suggest a fix:

```
check startsch logs using kubectl (already set up, startsch is in the startsch namespace). why is etk.bme.hu not syncing? it was recently renamed from kth, that might have something to do with it
```

Then I confirmed that it should apply the fix and asked it to open a pull request, which resulted in the issue being fixed in just under 6 minutes from the first prompt to a merged pull request. #footnote[This pull request is not part of this thesis.]

#bibliography("references.bib", title: "Bibliography", style: "ieee")

#set heading(numbering: none)

= Appendix

#ai-declaration-section(
  used: true,
  entries: (
    code: (
      tools: [DeepSeek V4 (OpenCode)],
      sections: [Section 7.5.1 (`CachedIcsCrypto`)],
      proportion: [1%],
      prompt: [Implementing encrypted on-disk caching for personal calendars (`CachedIcsCrypto`) based on the designed cryptographic scheme.],
    ),
    ideas: (
      tools: [Gemini 3 Pro (Google AI Studio)],
      sections: [Section 7.5.1],
      proportion: [3%],
      prompt: [Designing a way to cache sensitive data on disk. The design work was a 50-50 split between me and the AI.],
    ),
    text: (
      tools: [Gemini 4 Neon (Antigravity / T3 Code)],
      sections: [Összefoglaló, Abstract, Chapter 5 and 7 introductions],
      proportion: [2%],
      prompt: [Grammar and phrasing proofreading of the self-written Hungarian and English abstracts, and suggesting brief one-sentence chapter introductions.],
    ),
    images: (
      tools: [Gemini 4 Neon (Antigravity / T3 Code)],
      sections: [Sections 4.1, 4.2, 4.3, 7.4],
      proportion: [40%],
      prompt: [Writing a starting verion of the Mermaid source code for the system architecture diagram and the RFC 8305 Happy Eyeballs sequence diagram, as well as adjusting fonts in existing class diagrams and the database schema SVG.],
    ),
  ),
  aggregated: [1%],
  justification: [The architecture of StartSCH, the vast majority of its source code, and the substantive technical text of the thesis are my own work. I used generative AI for narrow, well-scoped subtasks: designing and implementing personal calendar cache encryption (Section 7.5.1), creating several Mermaid diagrams, proofreading grammar and phrasing.],
)
