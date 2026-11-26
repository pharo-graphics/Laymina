"
I edit a number parameter with a number input: integers when the default is an integer, floats otherwise, bounded by the minimum and maximum of the parameter when they are finite. See `LmParameterPresenter` for what all editors share.

## Examples

```
LmNumberParameterPresenter exampleGridGap
```
"
Class {
	#name : 'LmNumberParameterPresenter',
	#superclass : 'LmParameterPresenter',
	#category : 'Laymina-Spec2-Parameters',
	#package : 'Laymina-Spec2',
	#tag : 'Parameters'
}

{ #category : 'examples' }
LmNumberParameterPresenter class >> exampleGridGap [
	"Open an editor of the gap of a grid layout."

	<example>
	^ self instanceGridGap open
]

{ #category : 'instances' }
LmNumberParameterPresenter class >> instanceGridGap [
	"An editor of the gap of a grid layout."

	<sampleInstance>
	^ self for: (LmGridLayout parameters detect: [ :each | each selector = #gap ]) on: LmGridLayout new
]

{ #category : 'accessing' }
LmNumberParameterPresenter class >> kind [

	^ #number
]

{ #category : 'initialization' }
LmNumberParameterPresenter >> configureInput [

	parameter default isInteger ifFalse: [ input beFloat ].
	parameter minimum isInfinite ifFalse: [ input minimum: parameter minimum ].
	parameter maximum isInfinite ifFalse: [ input maximum: parameter maximum ]
]

{ #category : 'initialization' }
LmNumberParameterPresenter >> initializeInput [

	input := self newNumberInput.
	input whenNumberChangedDo: [ :number | self valueChanged: number ]
]

{ #category : 'updating' }
LmNumberParameterPresenter >> showValue: aNumber [

	input number: aNumber
]
