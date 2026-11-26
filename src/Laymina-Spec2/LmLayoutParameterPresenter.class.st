"
I edit a layout parameter with a drop list of the layout classes a user can choose (`LmLayout class>>namedLayoutClasses`). Choosing a class sets a new layout of that class, with its default parameters; choosing the class of the current layout keeps it. I do not edit the parameters of the chosen layout. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmLayoutParameterPresenter exampleGraphLayout
```
"
Class {
	#name : 'LmLayoutParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmLayoutParameterPresenter class >> exampleGraphLayout [
	"Open an editor of the layout of a graph."

	<example>
	^ self instanceGraphLayout open
]

{ #category : 'instances' }
LmLayoutParameterPresenter class >> instanceGraphLayout [
	"An editor of the layout of a graph, which places its top-level nodes."

	<sampleInstance>
	^ self
		  for: ((LmParameter layout: #layout)
			   label: 'Layout';
			   yourself)
		  on: LmGraph new
]

{ #category : 'accessing' }
LmLayoutParameterPresenter class >> kind [

	^ #layout
]

{ #category : 'initialization' }
LmLayoutParameterPresenter >> initializeInput [

	input := self newDropList.
	input display: [ :each | each layoutName ].
	input items: LmLayout namedLayoutClasses asArray.
	input whenSelectedItemChangedDo: [ :each | self layoutClassChosen: each ]
]

{ #category : 'private' }
LmLayoutParameterPresenter >> layoutClassChosen: aClass [
	"A user chose aClass: the parameter takes a new layout of that class, unless it already holds one."

	aClass = self currentValue class ifTrue: [ ^ self ].
	self valueChanged: aClass new
]

{ #category : 'updating' }
LmLayoutParameterPresenter >> showValue: aLayout [

	input selectItem: aLayout class
]
