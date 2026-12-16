// Regression test for shader-slang/slang#13376: an array of matrices with an explicit
// `row_major`/`column_major` layout can be passed to, or assigned to, a plain array of the
// same matrix type. Since #12992 an explicit layout qualifies the matrix element type of a
// declarator, so `row_major float4x4 m[2]` has type `matrix<float,4,4,RowMajor>[2]`; without
// an array layout-coercion rule such arrays no longer converted to their plain counterparts
// (E30019 naming the same type on both sides, since matrix layouts are not printed).

// Value semantics: a matrix layout is a property of how a matrix is packed in memory, not of
// its value, so converting an array either way must preserve every element.
//TEST:INTERPRET(filecheck=CHECK): -entry interpretMain

// Compile coverage on every target, in both directions relative to the target default: the
// `row_major` members differ from a column-major default and the `column_major` members from
// a row-major default, so both the type-folding and the element-wise lowering paths run.
//TEST:COMPILE: -target hlsl -profile cs_6_0 -entry main -stage compute tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target hlsl -profile cs_6_0 -entry main -stage compute -matrix-layout-column-major tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target spirv -profile cs_6_0 -entry main -stage compute tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target spirv -profile cs_6_0 -entry main -stage compute -matrix-layout-column-major tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target glsl -profile cs_6_0 -entry main -stage compute tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target glsl -profile cs_6_0 -entry main -stage compute -matrix-layout-column-major tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target metal -profile cs_6_0 -entry main -stage compute tests/language-feature/types/matrix-layout-array-coercion.slang
//TEST:COMPILE: -target metal -profile cs_6_0 -entry main -stage compute -matrix-layout-column-major tests/language-feature/types/matrix-layout-array-coercion.slang

struct Skin
{
    row_major float2x3 joints[2];
}

cbuffer Params
{
    Skin skin;
    row_major float4x4 bones[2];
    column_major float4x4 columns[2];
}

StructuredBuffer<Skin> skinBuffer;

typealias RowMajorMatrix23 = matrix<float, 2, 3, MatrixLayoutMode.RowMajor>;
typealias ColumnMajorMatrix23 = matrix<float, 2, 3, MatrixLayoutMode.ColumnMajor>;

// A plain array parameter receiving explicitly laid-out arrays.
float sumPlain(float4x4 m[2])
{
    return m[0][0][0] + m[1][1][1];
}

// An explicitly laid-out array parameter receiving a plain array (this gap predates the
// regression and is covered by the same coercion rule).
float sumColumnMajor(ColumnMajorMatrix23 m[2])
{
    return m[0][0][0] + m[1][1][2];
}

[shader("compute")]
[numthreads(1, 1, 1)]
void main(uint3 tid : SV_DispatchThreadID)
{
    // cbuffer row_major / column_major array -> plain local.
    float4x4 localBones[2] = bones;
    float4x4 localColumns[2] = columns;

    // cbuffer array -> plain parameter, in both layout directions.
    float a = sumPlain(bones);
    float b = sumPlain(columns);

    // Struct field in a cbuffer, and buffer element field, -> plain local.
    float2x3 localJoints[2] = skin.joints;
    float2x3 bufferedJoints[2] = skinBuffer[0].joints;

    // Plain local -> explicitly laid-out local.
    row_major float4x4 rowLocal[2] = localBones;
    column_major float4x4 columnLocal[2] = localColumns;

    // Nested arrays of matrices.
    row_major float2x3 rowNested[2][2];
    float2x3 plainNested[2][2] = rowNested;
    plainNested[0][0][0][0] = a + b + localBones[0][0][0] + localColumns[1][1][1] +
        localJoints[0][0][0] + bufferedJoints[0][0][0] + rowLocal[0][0][0] +
        columnLocal[1][1][1] + plainNested[1][0][0][0];
}

void interpretMain()
{
    float2x3 src[2];
    src[0] = float2x3(1, 2, 3, 4, 5, 6);
    src[1] = float2x3(7, 8, 9, 10, 11, 12);

    // Plain array -> column_major local: element values are preserved, not transposed.
    ColumnMajorMatrix23 columnMajor[2] = src;
    printf("%d\n", (int)columnMajor[0][0][0]);
    // CHECK: 1
    printf("%d\n", (int)columnMajor[1][1][2]);
    // CHECK: 12

    // column_major local -> plain local: preserved in the other direction too.
    float2x3 roundTripped[2] = columnMajor;
    printf("%d\n", (int)roundTripped[0][1][2]);
    // CHECK: 6

    // Plain argument -> column_major-layout parameter, and back.
    printf("%d\n", (int)sumColumnMajor(src));
    // CHECK: 13

    // column_major argument -> plain parameter.
    ColumnMajorMatrix23 explicitSrc[2] = src;
    printf("%d\n", (int)sumColumnMajor(explicitSrc));
    // CHECK: 13

    // Nested arrays: plain -> row_major -> plain.
    float2x3 nested[2][2];
    nested[0][0] = src[0];
    nested[0][1] = src[1];
    nested[1][0] = src[0];
    nested[1][1] = src[1];
    RowMajorMatrix23 rowMajorNested[2][2] = nested;
    float2x3 nestedBack[2][2] = rowMajorNested;
    printf("%d\n", (int)nestedBack[1][0][1][2]);
    // CHECK: 6
}
