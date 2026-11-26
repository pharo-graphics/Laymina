"
I am the root of Laymina layouts: an algorithm placing the sibling nodes of one level. A subclass implements `place:`, which takes an `LmLevel` and answers an `LmPlacement`, and describes itself on the class side with `layoutName`, `description` and `parametersOn:`.

## Examples

```
LmLayout exampleCollectionHierarchy.
LmTreeLayout exampleCollectionHierarchy
```

## Design Rationale

- A layout only holds parameters; the state of a computation lives in method temporaries or in a run object (`LmTreeLayoutRun`, `LmForceLayoutStepper`). One instance can therefore be shared by many containers, which is what layout inheritance does.
- Layouts see a single level: nesting, padding and edge routing are done by `LmLayoutEngine` and `LmRouter`, so each algorithm stays small.
- **Parameters are described to a builder.** A layout class sends one message per parameter to the `LmParameterBuilder` it receives in `parametersOn:` (`number:`, `choice:`, ...) and configures the `LmParameter` answered. `parameters` collects them with a plain builder, and `initialize` applies their defaults, so the description and the defaults cannot drift apart. A tool passes its own builder subclass to get something else from the same description (the layout studio of `Laymina-Spec2` gets editors), and the core does not know that tool.
- Layouts are tolerant: they make a reasonable choice for graphs that do not fit them (a tree layout on a cyclic graph takes a spanning forest) and document it in their comment.

## Usage

1. A user creates a layout (`LmTreeLayout new`), sets parameters, and gives it to a container with `LmNodeContainer>>layout:`.
2. `LmLayoutEngine>>layOut:` sends `place:` once per container using it.
3. Tools read `parameters`, `layoutName` and `description`, or send `parametersOn:` with their own builder.

Layouts are mutable through their parameter setters and are otherwise stateless.

## Invariants and Assumptions

- `place:` places every node of its level and never changes the level or its nodes.
"
Class {
	#name : 'LmLayout',
	#superclass : 'Object',
	#category : 'Laymina-Layouts',
	#package : 'Laymina',
	#tag : 'Layouts'
}

{ #category : 'describing' }
LmLayout class >> description [
	"Answer one or two sentences telling a user what my kind of layout does."

	^ self subclassResponsibility
]

{ #category : 'examples' }
LmLayout class >> exampleCollectionHierarchy [
	"Inspect the result of my default instance laying out a small class hierarchy."

	<example>
	| graph |
	graph := LmGraph instanceCollectionHierarchy.
	graph layout: self instanceDefault.
	^ graph computeLayout inspect
]

{ #category : 'instances' }
LmLayout class >> instanceDefault [
	"A layout with the default parameters; an abstract class answers its first concrete subclass."

	<sampleInstance>
	^ self isAbstract
		  ifTrue: [ (self allSubclasses reject: [ :each | each isAbstract ]) first new ]
		  ifFalse: [ self new ]
]

{ #category : 'testing' }
LmLayout class >> isAbstract [

	^ self == LmLayout
]

{ #category : 'describing' }
LmLayout class >> layoutName [
	"Answer the name a user sees for my kind of layout."

	^ self subclassResponsibility
]

{ #category : 'describing' }
LmLayout class >> namedLayoutClasses [
	"Answer the layout classes a user can choose, those answering a layoutName, sorted by that name."

	^ (LmLayout allSubclasses select: [ :each | each class includesSelector: #layoutName ]) asSortedCollection: [ :a :b |
		  a layoutName <= b layoutName ]
]

{ #category : 'private - demo' }
LmLayout class >> notATreeGraph [
	"Answer a graph that is not a tree, to show the spanning forest tree layouts take: two roots (#a and #x), a node with two parents (#d, under #b and #c), a cycle (#e to #b), a loop (#c on itself) and nodes of different sizes."

	| graph |
	graph := LmGraph new.
	graph nodes: #( #a #b #c #d #e #x #y ) extent: [ :each |
		(each = #c
			 ifTrue: [ 80 ]
			 ifFalse: [ 30 ]) @ 20 ].
	#( #( #a #b ) #( #a #c ) #( #b #d ) #( #c #d ) #( #b #e ) #( #e #b ) #( #c #c ) #( #x #y ) ) do: [ :each |
		graph addEdgeFromModel: each first toModel: each last ].
	^ graph
]

{ #category : 'describing' }
LmLayout class >> parameters [
	"Answer the LmParameter objects describing what a user can tune on my instances, as parametersOn: describes them."

	| builder |
	builder := LmParameterBuilder new.
	self parametersOn: builder.
	^ builder parameters
]

{ #category : 'describing' }
LmLayout class >> parametersOn: aBuilder [
	"Describe to aBuilder what a user can tune on my instances (see LmParameterBuilder): one message per parameter, whose answer is configured with a label, a default, a range or choices and a help. Subclasses send super first, so that inherited parameters come first."

	
]

{ #category : 'resolving' }
LmLayout >> effectiveLayoutFor: aContainer [
	"I am the layout that places the children of aContainer."

	^ self
]

{ #category : 'initialization' }
LmLayout >> initialize [

	super initialize.
	self class parameters do: [ :each | each value: each default in: self ]
]

{ #category : 'private' }
LmLayout >> offsetOf: aSize in: aRoom aligned: aSymbol [
	"Answer where something of aSize starts in aRoom when aligned at its #start, #center or #end."

	aSymbol = #start ifTrue: [ ^ 0 ].
	aSymbol = #end ifTrue: [ ^ aRoom - aSize ].
	^ aRoom - aSize / 2
]

{ #category : 'placing' }
LmLayout >> place: aLevel [
	"Answer an LmPlacement giving a position to each node of aLevel. I never change aLevel nor its nodes."

	^ self subclassResponsibility
]
