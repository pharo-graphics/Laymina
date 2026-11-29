"
I describe one tunable parameter of a layout: its kind (`#number`, `#boolean`, `#point`, `#choice`, `#layout`), the selector of its accessors, a label, a default value, a range or choices, and a help text. A layout parameter may be inheritable (`beInheritable`): it then also accepts an `LmInheritedLayout`, as the layout of a node does. I am pure data. A layout class never creates me directly: it describes its parameters to an `LmParameterBuilder`, which creates me and answers me to configure.

## Examples

```
LmParameter exampleAllKinds.
LmParameter exampleTreeLayoutParameters
```

## Design Rationale

- Unlike Roassal's layout fields, I hold no widget: describing a parameter and editing it are separate concerns, so I live in the core and any UI can use me.
- My default describes the value each layout sets in its own `initialize`; tools apply it with `applyDefaultTo:` (reset a layout), and the layout never reads it.
- `accepts:` checks a value against my kind and range, so a test can check every default.

## Usage

1. `LmParameterBuilder` creates me with `number:`, `boolean:`, `point:`, `choice:` or `layout:` when a layout class describes its parameters in `parametersOn:`; the layout class then sets my label, default, range or choices and help.
2. Tools use `valueIn:`, `value:in:` and `applyDefaultTo:`; `LmParameterBuilder>>applyDefaultsTo:` applies all the defaults of a description.

I am configured once in `parametersOn:` and then only read.
"
Class {
	#name : 'LmParameter',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'selector',
		'label',
		'default',
		'minimum',
		'maximum',
		'choices',
		'help',
		'inheritable'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'instance creation' }
LmParameter class >> boolean: aSelector [

	^ self new setKind: #boolean selector: aSelector default: false
]

{ #category : 'instance creation' }
LmParameter class >> choice: aSelector [

	^ self new setKind: #choice selector: aSelector default: #none
]

{ #category : 'examples' }
LmParameter class >> exampleAllKinds [
	"Inspect one parameter of each kind."

	<example>
	^ {
		  self instanceNumber.
		  self instanceBoolean.
		  self instancePoint.
		  self instanceChoice.
		  self instanceLayout } inspect
]

{ #category : 'examples' }
LmParameter class >> exampleTreeLayoutParameters [
	"Inspect what a layout studio would show for the tree layout."

	<example>
	^ LmTreeLayout parameters inspect
]

{ #category : 'instances' }
LmParameter class >> instanceBoolean [

	<sampleInstance>
	^ (self boolean: #isSquare)
		  label: 'Square';
		  default: true;
		  yourself
]

{ #category : 'instances' }
LmParameter class >> instanceChoice [

	<sampleInstance>
	^ (self choice: #orientation)
		  label: 'Orientation';
		  choices: #( #topDown #leftRight );
		  default: #topDown;
		  yourself
]

{ #category : 'instances' }
LmParameter class >> instanceLayout [

	<sampleInstance>
	^ (self layout: #childLayout)
		  label: 'Layout of the children';
		  default: LmFlowLayout new;
		  yourself
]

{ #category : 'instances' }
LmParameter class >> instanceNumber [

	<sampleInstance>
	^ (self number: #gap)
		  label: 'Gap';
		  default: 10;
		  minimum: 0;
		  help: 'Space between two nodes.';
		  yourself
]

{ #category : 'instances' }
LmParameter class >> instancePoint [

	<sampleInstance>
	^ (self point: #origin)
		  label: 'Origin';
		  default: 0 @ 0;
		  yourself
]

{ #category : 'instance creation' }
LmParameter class >> layout: aSelector [

	^ self new setKind: #layout selector: aSelector default: LmGridLayout new
]

{ #category : 'instance creation' }
LmParameter class >> number: aSelector [

	^ self new setKind: #number selector: aSelector default: 0
]

{ #category : 'instance creation' }
LmParameter class >> point: aSelector [

	^ self new setKind: #point selector: aSelector default: 0 @ 0
]

{ #category : 'using' }
LmParameter >> accepts: anObject [
	"Answer whether anObject is a valid value for the parameter I describe."

	kind = #number ifTrue: [ ^ anObject isNumber and: [ anObject between: minimum and: maximum ] ].
	kind = #boolean ifTrue: [ ^ #( true false ) includes: anObject ].
	kind = #point ifTrue: [ ^ anObject isPoint ].
	kind = #choice ifTrue: [ ^ choices includes: anObject ].
	kind = #layout ifTrue: [
		^ (anObject class includesBehavior: LmLayout) or: [ self isInheritable and: [ anObject class == LmInheritedLayout ] ] ].
	^ false
]

{ #category : 'using' }
LmParameter >> applyDefaultTo: aLayout [
	"Set me to my default value in aLayout, as a tool resetting a layout does."

	self value: default in: aLayout
]

{ #category : 'configuring' }
LmParameter >> beInheritable [
	"A layout parameter only: the value may also be an LmInheritedLayout, the layout of the parent of a node."

	inheritable := true
]

{ #category : 'accessing' }
LmParameter >> choices [

	^ choices
]

{ #category : 'accessing' }
LmParameter >> choices: aCollection [

	choices := aCollection
]

{ #category : 'accessing' }
LmParameter >> default [

	^ default
]

{ #category : 'accessing' }
LmParameter >> default: anObject [

	default := anObject
]

{ #category : 'accessing' }
LmParameter >> help [

	^ help
]

{ #category : 'accessing' }
LmParameter >> help: aString [

	help := aString
]

{ #category : 'accessing' }
LmParameter >> isInheritable [

	^ inheritable ifNil: [ false ]
]

{ #category : 'accessing' }
LmParameter >> kind [

	^ kind
]

{ #category : 'accessing' }
LmParameter >> label [

	^ label
]

{ #category : 'accessing' }
LmParameter >> label: aString [

	label := aString
]

{ #category : 'accessing' }
LmParameter >> maximum [

	^ maximum
]

{ #category : 'accessing' }
LmParameter >> maximum: aNumber [

	maximum := aNumber
]

{ #category : 'accessing' }
LmParameter >> minimum [

	^ minimum
]

{ #category : 'accessing' }
LmParameter >> minimum: aNumber [

	minimum := aNumber
]

{ #category : 'printing' }
LmParameter >> printOn: aStream [

	aStream
		nextPutAll: 'LmParameter(';
		print: kind;
		space;
		print: selector;
		nextPut: $)
]

{ #category : 'accessing' }
LmParameter >> selector [

	^ selector
]

{ #category : 'initialization' }
LmParameter >> setKind: aSymbol selector: aSelector default: anObject [

	kind := aSymbol.
	selector := aSelector.
	default := anObject.
	label := aSelector asString.
	minimum := Float negativeInfinity.
	maximum := Float infinity.
	choices := #(  ).
	help := ''
]

{ #category : 'using' }
LmParameter >> value: anObject in: aLayout [
	"Set the parameter I describe in aLayout."

	aLayout perform: selector asMutator with: anObject
]

{ #category : 'using' }
LmParameter >> valueIn: aLayout [
	"Answer the current value of the parameter I describe in aLayout."

	^ aLayout perform: selector
]
