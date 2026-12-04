# C#V Verification

Use the C#V Verification package in your project to enable the C#V contract verification. The package contains the toolchain that runs the verifier and reports verification errors at compilation time.

## Supported platforms

The C#V Verification package is supported on Windows, Linux and macOS (macOS is untested).

The project platform must be `x64`. `AnyCPU` is *not* supported.

## Setup

1. Reference the package:

```xml
<ItemGroup>
    <PackageReference Include="C-Sharp-V.Verification" Version="1.2.0" />
</ItemGroup>
```

The code stays unchanged: there is nothing to call in this package.

2. Enable the `GenerateDocumentationFile` property in your project file:

```xml
<PropertyGroup>
    <GenerateDocumentationFile>true</GenerateDocumentationFile>
</PropertyGroup>
```

C#V relies on this property to verify the documentation tags.

3. Enable the verification. We recommend doing it in a dedicated configuration since it is a lengthy operation:

```xml
<PropertyGroup Condition="'$(Configuration)'=='Verification'">
    <CawdVerify>true</CawdVerify>
</PropertyGroup>
```

## Documentation

See the [full documentation][csharpv-verification-readme] for the list of documentation tags this package supports.

[csharpv-verification-readme]: https://github.com/C-Sharp-V/Verification/blob/master/README.md
