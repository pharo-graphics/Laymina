"
I collect the parameters a layout class describes in `parametersOn:`. Each message (`number:`, `boolean:`, `point:`, `choice:`, `layout:`) creates an `LmParameter` of that kind for a selector, records it, and answers it so that the layout class sets its label, default, range or choices and help. `parameters` answers them in order.

## Examples

```
LmParameterBuilder exampleGrid
```

## Design Rationale

- **A builder instead of a collection.** A layout class talks to me instead of creating `LmParameter` objects itself, so a tool can pass a subclass of mine that does more for each message, without the core knowing that tool: `LmParameterFormBuilder` (package `Laymina-Spec2`) also chooses an editor per message.
- **The message is the kind.** A subclass overriding `number:` knows it deals with a number parameter, with no test on a kind symbol.
- **Order is kept.** Parameters come in the order they are described, inherited ones first since `parametersOn:` sends super first; `applyDefaultsTo:` relies on it (see `LmGridLayout class>>parametersOn:`).

## Usage

1. `LmLayout class>>parameters` creates me, sends `parametersOn:` to the layout class with me, and answers my `parameters`; tools read them, or send me `applyDefaultsTo:` to reset a layout to the described defaults.
2. A tool may create a subclass of mine and send `parametersOn:` itself.
3. I am used for one description and then dropped.
"
Class {
	#name : 'LmParameterBuilder',
	#superclass : 'Object',
	#instVars : [
		'parameters'
	],
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmParameterBuilder class >> exampleGrid [
	"Inspect the parameters the grid layout describes to a builder."

	<example>
	^ self instanceGrid parameters inspect
]

{ #category : 'instances' }
LmParameterBuilder class >> instanceGrid [
	"A builder that the grid layout described its parameters to."

	<sampleInstance>
	| builder |
	builder := self new.
	LmGridLayout parametersOn: builder.
	^ builder
]

{ #category : 'using' }
LmParameterBuilder >> applyDefaultsTo: aLayout [
	"Set each parameter I built to its default value in aLayout: a tool resets a layout to its description with me."

	self parameters do: [ :each | each applyDefaultTo: aLayout ]
]

{ #category : 'describing' }
LmParameterBuilder >> boolean: aSelector [
	"Describe a boolean parameter read by aSelector and set by its mutator; answer it to configure."

	^ self record: (LmParameter boolean: aSelector)
]

{ #category : 'describing' }
LmParameterBuilder >> choice: aSelector [
	"Describe a parameter choosing among symbols, read by aSelector and set by its mutator; answer it to configure."

	^ self record: (LmParameter choice: aSelector)
]

{ #category : 'initialization' }
LmParameterBuilder >> initialize [

	super initialize.
	parameters := OrderedCollection new
]

{ #category : 'describing' }
LmParameterBuilder >> layout: aSelector [
	"Describe a parameter holding a layout, read by aSelector and set by its mutator; answer it to configure."

	^ self record: (LmParameter layout: aSelector)
]

{ #category : 'describing' }
LmParameterBuilder >> number: aSelector [
	"Describe a number parameter read by aSelector and set by its mutator; answer it to configure."

	^ self record: (LmParameter number: aSelector)
]

{ #category : 'accessing' }
LmParameterBuilder >> parameters [
	"Answer the parameters described so far, in the order they were described."

	^ parameters asArray
]

{ #category : 'describing' }
LmParameterBuilder >> point: aSelector [
	"Describe a point parameter read by aSelector and set by its mutator; answer it to configure."

	^ self record: (LmParameter point: aSelector)
]

{ #category : 'private' }
LmParameterBuilder >> record: aParameter [
	"Record aParameter and answer it, so that the sender configures it."

	parameters add: aParameter.
	^ aParameter
]
