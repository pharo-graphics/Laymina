"
I stand for ""the layout of my parent"": I am the default layout of every `LmNode`, so nodes use the layout of their parent until given their own.

```
   graph       layout: LmTreeLayout
     box       layout: me             -> resolves to LmTreeLayout
       inner   layout: me             -> resolves to LmTreeLayout
     other     layout: LmGridLayout   -> its own
```

## Examples

```
LmInheritedLayout exampleResolvedLayout
```

## Design Rationale

- I am a Null Object: nodes always have a layout, and `effectiveLayoutFor:` resolves me polymorphically instead of checking for nil.
- I am not an `LmLayout`: I cannot place anything, only point to the layout that does.
- I answer a `layoutName` (Inherited) and describe no parameter (`parametersOn:`), so the editor of an inheritable layout parameter offers me. Not being an `LmLayout`, I am not in `LmLayout class>>namedLayoutClasses`.

## Usage

`LmNode>>initialize` creates me; `LmNodeContainer>>effectiveLayout` sends me `effectiveLayoutFor:`. I am stateless.
"
Class {
	#name : 'LmInheritedLayout',
	#superclass : 'Object',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'examples' }
LmInheritedLayout class >> exampleResolvedLayout [
	"Inspect the layout a class node of a package resolves to: its parent's."

	<example>
	^ (self instanceDefault effectiveLayoutFor: (LmGraph instanceNestedPackages nodeFor: #Array)) inspect
]

{ #category : 'instances' }
LmInheritedLayout class >> instanceDefault [

	<sampleInstance>
	^ self new
]

{ #category : 'describing' }
LmInheritedLayout class >> layoutName [
	"Answer the name tools show for me."

	^ 'Inherited'
]

{ #category : 'describing' }
LmInheritedLayout class >> parametersOn: aBuilder [
	"I have nothing to tune: I only point to the layout of the parent."

	
]

{ #category : 'resolving' }
LmInheritedLayout >> effectiveLayoutFor: aContainer [
	"Answer the layout of the parent of aContainer."

	^ aContainer parent effectiveLayout
]
