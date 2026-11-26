"
I edit a boolean parameter with a check box. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmBooleanParameterPresenter exampleGridSquare
```
"
Class {
	#name : 'LmBooleanParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmBooleanParameterPresenter class >> exampleGridSquare [
	"Open an editor of the square option of a grid layout."

	<example>
	^ self instanceGridSquare open
]

{ #category : 'instances' }
LmBooleanParameterPresenter class >> instanceGridSquare [
	"An editor of the square option of a grid layout."

	<sampleInstance>
	^ self for: (LmGridLayout parameters detect: [ :each | each selector = #isSquare ]) on: LmGridLayout new
]

{ #category : 'accessing' }
LmBooleanParameterPresenter class >> kind [

	^ #boolean
]

{ #category : 'initialization' }
LmBooleanParameterPresenter >> initializeInput [

	input := self newCheckBox.
	input whenChangedDo: [ self valueChanged: input state ]
]

{ #category : 'updating' }
LmBooleanParameterPresenter >> showValue: aBoolean [

	input state: aBoolean
]
