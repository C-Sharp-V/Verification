# C#V Verification

[![Build status](https://ci.appveyor.com/api/projects/status/5ju70pv9ous66y69?svg=true)](https://ci.appveyor.com/project/dlebansais/verification)
[![NuGet](https://img.shields.io/nuget/v/C-Sharp-V.Verification.svg)](https://www.nuget.org/packages/C-Sharp-V.Verification)

Use the C#V Verification package in your project to enable the C#V contract verification. The package contains the toolchain that runs the verifier and reports verification errors at compilation time.

In addition to that, a separate [analyzer][csharpv-analyzer] package can be installed to report errors in the IDE.

Finally, [the C#V compiler][csharpv-compiler], a modified version of the C# compiler that supports additional features, can be installed to enable the use of the `old` operator in postconditions.

## Supported platforms

The C#V Verification package is supported on Windows, Linux and macOS (macOS is untested).

The project platform must be `x64`. `AnyCPU` is *not* supported.

## Setup

1. Install Dafny 4.11. C#V relies on Dafny for the verification step. Instructions can be found [here](https://dafny.org/latest/Installation), and most users can refer to the "NuGet (Binary)" section in that page, with the version given explicitly:

```text
dotnet tool install --global Dafny --version 4.11.0
```

The .NET tool does not include the Z3 solver that Dafny uses: as that section explains, also install [Z3 4.12.1](https://github.com/Z3Prover/z3/releases/tag/z3-4.12.1) and add its `bin` folder to the `PATH`. Alternatively, the Windows release of Dafny, [dafny-4.11.0-x64-windows-2022.zip](https://github.com/dafny-lang/dafny/releases/tag/v4.11.0), includes Z3: extract it and add its `dafny` folder to the `PATH`.

2. Reference the package:

```xml
<ItemGroup>
    <PackageReference Include="C-Sharp-V.Verification" Version="1.2.7" />
</ItemGroup>
```

The code stays unchanged: there is nothing to call in this package.

3. Enable the `GenerateDocumentationFile` property in your project file:

```xml
<PropertyGroup>
    <GenerateDocumentationFile>true</GenerateDocumentationFile>
</PropertyGroup>
```

C#V relies on this property to verify the documentation tags.

4. Enable the verification. We recommend doing it in a dedicated configuration since it is a lengthy operation:

```xml
<PropertyGroup Condition="'$(Configuration)|$(Platform)'=='Verification|x64'">
    <CawdVerify>true</CawdVerify>
</PropertyGroup>
```

(CAWD stands for Contract Analysis With Dafny.)

The verification can also be enabled from the command line, with `-p:CawdVerify=true`. This works with any configuration, for example `dotnet build -c Release -p:CawdVerify=true`.

5. Optionally, set the options of the CAWD compiler. The defaults are shown below.

```xml
<PropertyGroup>
    <csharpv_compiler_pipe_count>16</csharpv_compiler_pipe_count>
    <csharpv_compiler_thread_count>0</csharpv_compiler_thread_count>
    <csharpv_compiler_timeout>0</csharpv_compiler_timeout>
</PropertyGroup>
```

+ Increase the pipe count if you start many verifications at the same time. Too many simultaneous verifications can fail, but with a higher pipe count they just wait for a free pipe and continue.
+ Increase the thread count if you run many verifications in parallel. The default is 0, which means that the number of threads is automatically set to the number of logical processors.
+ Increase the inactivity timeout to keep the CAWD compiler running for a longer (or shorter) time after the last verification. The value is a number of seconds. A large value keeps the compiler running, serving verification requests as they come. A small value restarts the compiler every time. 0 means the default, an average time of 60 seconds.

## Usage

C#V introduces five new documentation tags. Add these tags to your code to specify your code contracts. The verification step will check that the contracts are satisfied.

### Preconditions

Preconditions provide a way to document the conditions that a method, a constructor or an accessor requires.

Syntax:

`<precondition condition="expr" cref="type">description</precondition>`

or, on a property or an indexer:

`<precondition condition="expr" cref="type" accessor="get|set">description</precondition>`

where

`condition="expr"` is the text of a boolean expression. The given boolean expression must be valid in the context of any client call (a client must be able to check the condition before the call).

`cref="type"` is the type of the exception, written as in the `cref` attribute of an `<exception>` tag.

`accessor="get"` or `accessor="set"` selects the accessor of a property or an indexer the precondition applies to. This attribute is optional, and you can have separate preconditions for the getter and setter. Without an `accessor` attribute the precondition applies to both.

`description` is a description of the precondition and is optional.

Example:

```cs
public class DatabaseOperations
{
    /// <precondition condition="count >= 0" cref="ArgumentOutOfRangeException">
    /// The count must not be negative.
    /// </precondition>
    public static void ReadRecords(int count)
    {
        ...
    }
}
```

### Postconditions

Postconditions provide a way to document what a method, a constructor or an accessor ensures upon return.

Syntax:

`<postcondition condition="expr">description</postcondition>`

or, on a property or an indexer:

`<postcondition condition="expr" accessor="get|set">description</postcondition>`

where

`condition="expr"` is the text of a boolean expression. The given boolean expression must be valid in the context of any client call. The name `result` represents the return value of the method or of the `get` accessor. This attribute is required.

If [the C#V compiler][csharpv-compiler] is used, the `old` operator gives the value of an expression on entry to the member, as in `Count == old Count + 1`.

`accessor="get"` or `accessor="set"` selects the accessor of a property or an indexer the postcondition applies to. This attribute is optional, and you can have separate postconditions for the getter and setter. Without an `accessor` attribute the postcondition applies to both.

`description` is a description of the postcondition and is optional.

Example:

```cs
public class MoreMath
{
    /// <postcondition condition="result >= 0">
    /// The result is never <see cref="float.NaN"/> and is non-negative.
    /// </postcondition>
    public static float Square(float value)
    {
        return float.IsNaN(value)
            ? 0
            : value * value;
    }
}
```

### Non-throwing members

Use `<nothrow>` to declare that a method, a constructor or an accessor throws no exception other than those of its preconditions, `OutOfMemoryException` or `StackOverflowException`.

Syntax:

`<nothrow/>`

or, on a property or an indexer:

`<nothrow accessor="get|set"/>`

The tag has no content, and no attribute other than `accessor`. `accessor="get"` or `accessor="set"` selects the accessor of a property or an indexer the tag applies to. This attribute is optional. Without an `accessor` attribute the tag applies to both.

Example:

```cs
public class MoreMath
{
    /// <precondition condition="values is not null" cref="ArgumentNullException">
    /// The values are required.
    /// </precondition>
    /// <nothrow/>
    public static int Count(int[] values)
    {
        ArgumentNullException.ThrowIfNull(values);
        return values.Length;
    }
}
```

### Type invariants

The `<invariant>` tag documents an invariant of a type: a condition that holds for every instance of the type once it is constructed.

Syntax:

`<invariant condition="expr">description</invariant>`

where

`condition="expr"` is the text of a boolean expression, evaluated on an instance of the type. This attribute is required.

`description` is a description of the invariant and is optional.

A type can have several `<invariant>` tags: its invariant is the conjunction of their conditions. The invariant of a class also applies to the classes that derive from it, directly or indirectly. For a partial type, the tags of all its parts apply.

The condition can read only state that doesn't change after the construction of the instance or, in a class, state that only the code of the same assembly can change, such as a property with a `private` or `internal` `set` accessor.

The members that change this state must keep the invariant: it can be broken between two assignments, but it must hold when the member calls another member and when it ends.

Example:

```cs
/// <summary>Represents the contract of an assembly.</summary>
/// <invariant condition="!Namespaces.IsDefault">
/// The list of namespaces is never the default value.
/// </invariant>
public record AssemblyContract(string Name, ImmutableArray<NamespaceContract> Namespaces)
{
    public ImmutableArray<NamespaceContract> Namespaces { get; init => field = value.IsDefault ? [] : value; } = Namespaces.IsDefault ? [] : Namespaces;
}
```

### Loop invariants

The verifier knows nothing about the variables that a loop assigns, in the body and after the loop. If a postcondition depends on what the loop computed, or if a counter must be proved not to overflow, add loop invariants: conditions that remain true at each iteration. A loop that doesn't need them is verified without any.

Loop invariants are not documentation tags. They are written in plain C#, as calls of `Loop.Invariant`, a method provided by a separate package, [C-Sharp-V.LoopInvariant][csharpv-loopinvariant].

Example:

```cs
using CSharpV.Contracts;

public static class ArrayStatistics
{
    /// <precondition cref="ArgumentNullException" condition="values is not null"/>
    /// <postcondition condition="0 &lt;= result &amp;&amp; result &lt;= values.Length">
    /// The count is at most the number of elements.
    /// </postcondition>
    public static int CountAbove(int[] values, int threshold)
    {
        ArgumentNullException.ThrowIfNull(values);

        int count = 0;
        foreach (int value in values)
        {
            Loop.Invariant(0 <= count && count <= values.Position);

            if (value > threshold)
                count = count + 1;
        }

        return count;
    }
}
```

In the invariant, `values.Position` is the number of elements that the loop has already processed. Without the invariant, the postcondition cannot be proved.

Critically, the calls have no effect at runtime: an attribute on the `Invariant` method removes them from the final binary, ensuring that the condition is not evaluated.

See the [readme of the package][csharpv-loopinvariant] for the setup and the complete rules, and the [Statistics demo][csharpv-statistics-demo] for more examples.

### Excluding types and members from verification

The `<unverified>` tag excludes a type or a member from the verification of the code contracts, and describes why.

Syntax:

`<unverified>description</unverified>`

or, without a description:

`<unverified/>`

where `description` is a free text that explains why the type or the member is not verified. It is not parsed or interpreted.

The main use of this tag is to exclude code containing features that are not supported, such as `ref struct`, and that don't participate in the verification of the rest of the code.

Use it sparingly: it lowers the confidence in the verification of the code contracts.

Example:

```cs
/// <summary>Converts a condition source to and from JSON.</summary>
/// <unverified>Only called by the System.Text.Json source generator.</unverified>
internal sealed class ConditionSourceJsonConverter : JsonConverter<ConditionSource>
{
}

[JsonConverter(typeof(EnumJsonConverter<ConditionSource>))]
public enum ConditionSource
{
    ...
}
```

## Limitations

This section lists the current limitations of C#V.

+ Not all C# features are supported. For example, most `ref struct` types are not supported. For a summary and the complete list, see [this section of the translation library](https://github.com/C-Sharp-V/CawdTranslation/blob/master/Doc/CAWD-TranslationLibrary-Specifications.md#unsupported-feature-codes).
+ `AnyCPU` is not supported, only `x64`.
+ No 3rd-party library is supported yet. For a library to be supported it must be referenced in the contract catalog, and currently this catalog only contains the .NET runtime. It is only a matter of time before the catalog includes some 3rd-party libraries as well.

[csharpv-analyzer]: https://github.com/C-Sharp-V/Analyzer
[csharpv-compiler]: https://github.com/C-Sharp-V/roslyn
[csharpv-loopinvariant]: https://github.com/C-Sharp-V/LoopInvariant#readme
[csharpv-statistics-demo]: https://github.com/C-Sharp-V/Demo/blob/master/Statistics/README.md
